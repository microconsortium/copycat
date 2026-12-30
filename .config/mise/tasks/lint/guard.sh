#!/usr/bin/env bash
#MISE description="Lint the guard of the agents by its cases"
#MISE tags=["offline"]
#MISE sources=["{template/.*/**,.config/mise/tasks/lint/guard.sh}"]
#MISE outputs=[]
#MISE cache={ enabled = true }

# A task of copycat only. It runs the commands in the configs of the agents, in
# a project with a few managed files.
set -euo pipefail

# In a linked worktree, git gives hooks GIT_DIR, which would hide the project.
git_vars=$(git rev-parse --local-env-vars)
while IFS= read -r name; do unset "${name}"; done <<< "${git_vars}"

project=$(mktemp -d)
trap 'rm -rf "${project}"' EXIT
mkdir -p "${project}"/{.agents,.config/{agents,mise},sub,bin}
cp template/.config/agents/guard.* "${project}/.config/agents/"
printf '%064d  %s\n' 0 .vale.ini 0 "docs/a b.md" > "${project}/.config/mise/managed.sha256"
git -C "${project}" init --quiet
failed=0

hook='.. | .command? | strings | select(contains("guard"))'
claude=$(jq -r "${hook}" template/.claude/settings.json)
codex=$(jq -r "${hook}" template/.codex/hooks.json)
antigravity=$(jq -r "${hook}" template/.agents/hooks.json)

# expect <deny|pass> <agent> <event>: a hook runs in the folder of the session.
expect() {
  local got=pass out code=0 dir=. command
  case $2 in
    claude) command=${claude} ;;
    codex) command=${codex} dir=sub ;;
    *) command=${antigravity} dir=.agents ;;
  esac
  out=$(cd "${project}/${dir}" && CLAUDE_PROJECT_DIR=${project} sh -c "${command}" <<< "$3" 2>&1) || code=$?
  if [[ ${code} == 2 || ${out} == *'"deny"'* ]]; then
    got=deny
  elif [[ ${code} != 0 ]]; then
    got="exit code ${code}"
  fi
  if [[ ${got} != "$1" ]]; then
    echo "lint:guard: $2: ${got} in place of $1: $3 ${out}" >&2
    failed=1
  fi
}

# The commands of a shell. `\n` is a line end.
while read -r want command; do
  event=$(jq -cn --arg command "$(printf '%b' "${command}")" '{tool_name: "Bash", tool_input: {$command}}')
  expect "${want}" claude "${event}"
done << 'CASES'
deny git commit --no-verify -m x
deny git commit -nm "x y"
deny git -C sub commit -an
pass git commit -am "new notes"
pass git commit -m "docs: say why --no-verify is bad"
pass git push -n
pass git log --oneline -n 5
pass git grep -n -e --no-verify
pass git commit -m new -- -n
deny echo ok && git push --no-verify origin HEAD
deny git -c core.hooksPath=/dev/null commit -m x
deny git config set core.hookspath x
pass git config --get core.hooksPath
deny LEFTHOOK=0 git push
deny export LEFTHOOK=0; git push
pass LEFTHOOK_EXCLUDE=lychee git push
pass grep -rn LEFTHOOK=0 docs
deny timeout 60 mise x -- lefthook uninstall
deny cat ./sub/.env.production | head
deny cat .env*
deny head -5 mise.local.toml
pass cat .env.example > .env
pass ls -la . .env
pass docker run --env-file .env app
deny set -a; . ./.env
deny if true; then cat .env; fi
deny while read l; do echo $l; done < .env
deny echo "$(cat .env)"
deny X=$(grep TOKEN .env 2> /dev/null)
pass grep -n .env README.md
pass git ls-files | grep -A 3 .env
pass rg --hidden -g '*.md' .env
deny sed -n '1,5p' .env
deny grep -e TOKEN .env
deny jq -r .x mise.local.toml
pass git commit -m "$(cat <<'EOF'\ndocs: it's `git commit --no-verify`\nEOF\n)"
pass cat <<A <<\\B\r\ncat .env\r\nA\r\ncat .env\r\nB
deny cat <<'EOF'\nx\nEOF\ncat .env
pass echo $((1 << n)); echo "unterminated
pass echo it\\'s fine
pass ls # cat .env
deny echo a#b && cat .env
deny # Don't run the hooks\ngit commit --no-verify -m 'x'
CASES

# The names of the tools and fields of each agent. DIR is the project.
while read -r want agent event; do
  expect "${want}" "${agent}" "${event//DIR/${project}}"
done << 'EVENTS'
deny claude {"tool_name":"Edit","tool_input":{"file_path":"DIR/.vale.ini"}}
deny claude {"tool_name":"Write","tool_input":{"file_path":"DIR/docs/a b.md"}}
deny claude {"tool_name":"Write","tool_input":{"file_path":"DIR/.vale/styles/Base/New.yml"}}
pass claude {"tool_name":"Write","tool_input":{"file_path":"DIR/new/README.md"}}
pass claude {"tool_name":"Write","tool_input":{"file_path":"/none/.vale.ini"}}
deny codex {"tool_name":"apply_patch","cwd":"DIR/sub","tool_input":{"command":"*** Begin Patch\n*** Update File: ../.vale.ini\n@@\n*** End Patch"}}
deny codex {"tool_name":"apply_patch","cwd":"DIR","tool_input":{"command":"*** Begin Patch\n*** Update File: a\n*** Move to: .vale.ini\n*** End Patch"}}
pass codex {"tool_name":"apply_patch","cwd":"DIR","tool_input":{"command":"*** Begin Patch\n*** Add File: a.md\n+*** see .vale.ini\n*** End Patch"}}
deny antigravity {"toolCall":{"name":"run_command","args":{"CommandLine":"cat DIR/.env"}}}
deny antigravity {"toolCall":{"name":"write_file","args":{"Path":"DIR/.vale.ini"}}}
deny antigravity {"toolCall":{"name":"read_file","args":{"Path":"DIR/.env"}}}
pass antigravity {"toolCall":{"name":"read_file","args":{"Path":"DIR/.env.sops.yaml"}}}
pass antigravity {"toolCall":{"name":"read_file","args":{"Path":"DIR/.vale.ini"}}}
EVENTS

# A crash of the guard blocks the call.
expect "exit code 5" claude '{"tool_name":'
expect deny antigravity '{"tool_name":'

# Every call passes with a jq that fails, as a shim of mise without trust. So it
# does without a guard, as in an older branch.
printf '#!/bin/sh\nexit 1\n' > "${project}/bin/jq"
chmod +x "${project}/bin/jq"
event='{"tool_name":"Bash","tool_input":{"command":"cat .env"}}'
PATH=${project}/bin:${PATH} expect pass claude "${event}"
rm -r "${project}/.config/agents"
for agent in claude codex antigravity; do expect pass "${agent}" "${event}"; done

exit "${failed}"
