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
mkdir -p "${project}"/{.agents,.config/{agents,mise,lefthook},sub}
cp template/.config/agents/guard.* "${project}/.config/agents/"
printf '%064d  %s\n' 0 .vale.ini 0 .rumdl.toml 0 .config/lefthook/base.yml 0 "docs/a b.md" > "${project}/.config/mise/managed.sha256"
git -C "${project}" init --quiet
failed=0

# The configs without the lines of Jinja.
mkdir "${project}/configs"
for config in .claude/settings .codex/hooks .agents/hooks; do
  sed '/{%/d' "template/${config}.json.jinja" > "${project}/configs/${config%/*}.json"
done

# expect <deny|pass> <agent> <event>: a hook runs in the folder of the session.
expect() {
  local want=$1 agent=$2 event=$3 got=pass out decision code=0 command dir=${project}
  case ${agent} in
    claude) command=$(jq -r '.hooks.PreToolUse[].hooks[].command' "${project}/configs/.claude.json") ;;
    codex) command=$(jq -r '.hooks.PreToolUse[].hooks[].command' "${project}/configs/.codex.json") dir=${project}/sub ;;
    antigravity) command=$(jq -r '.guard.PreToolUse[].hooks[].command' "${project}/configs/.agents.json") dir=${project}/.agents ;;
    *) command="sh .config/agents/guard.sh ${agent}" ;;
  esac
  out=$(cd "${dir}" && CLAUDE_PROJECT_DIR=${project} sh -c "${command}" <<< "${event}" 2> "${project}/log") || code=$?
  if [[ ${agent} == antigravity && ${code} == 0 ]]; then
    # A deny is JSON with exit code 0: any other answer lets the call pass.
    decision=$(jq -r .decision <<< "${out}")
    if [[ ${decision} == deny ]]; then got=deny; fi
  elif [[ ${code} == 2 ]]; then
    got=deny
  elif [[ ${code} != 0 ]]; then
    got="exit code ${code}"
  fi
  if [[ ${got} != "${want}" ]]; then
    echo "lint:guard: ${agent}: ${got} in place of ${want}: ${event} ${out}" >&2
    cat "${project}/log" >&2
    failed=1
  fi
}

# The commands of a shell. `\n` is a line end.
while read -r want command; do
  event=$(jq -cn --arg command "$(printf '%b' "${command}")" --arg cwd "${project}" \
    '{tool_name: "Bash", $cwd, tool_input: {$command}}')
  expect "${want}" claude "${event}"
done << 'CASES'
deny git commit --no-verify -m x
deny git commit -nm "x y"
deny git commit -an
pass git commit -m "docs: say why --no-verify is bad"
pass git commit -am "new notes"
pass git commit -m new -- -n
deny git -C sub commit -m x -n
deny git -c core.hooksPath=/dev/null commit -m x
pass git -c user.name=x commit -m x
deny git config core.hooksPath /dev/null
pass git config core.hooksPath
pass git config --get core.hooksPath
deny git config set core.hookspath x
deny LEFTHOOK=0 git push
deny export LEFTHOOK=0; git push
pass LEFTHOOK_EXCLUDE=lychee git push
deny echo ok && git push --no-verify origin HEAD
pass git push -n
pass git
pass git --version
deny mise x -- lefthook uninstall
deny cat .env
deny cat ./sub/.env.production | head
pass cat .env.example
pass cp .env.example .env
deny cp .env /tmp/x
deny source .env
deny set -a; . ./.env
deny bash -c "cat .env"
deny echo "$(cat .env)"
deny X=$(grep TOKEN .env)
pass grep -n .env README.md
pass echo .env >> .gitignore
deny while read l; do echo $l; done < .env
deny head -5 mise.local.toml
pass ls -la .env && test -f .env
deny cat .env*
deny sed -i '' s/a/b/ .vale.ini
deny echo x >> .vale.ini
deny echo x > .config/agents/../lefthook/base.yml
deny cd .config && echo x > lefthook/base.yml
deny rm .rumdl.toml
deny mv .rumdl.toml .rumdl2.toml
deny cp x .rumdl.toml
pass cp .rumdl.toml /tmp/x
pass cat .vale.ini
pass echo x > README.md
pass mise x -- copier update --defaults --trust --conflict rej
pass mise run fmt
deny tee .copier-answers.yml < x
pass cat > notes.md <<'EOF'\ncat .env\ngit commit --no-verify\nEOF
deny cat > .vale.ini <<EOF\nx\nEOF
pass echo 2>&1 | tee log.txt
pass git commit -F - <<'EOF'\nfix: do not use --no-verify\nEOF
pass echo it\\'s fine
pass git log --oneline -n 5
pass echo "unterminated
pass rm -rf node_modules /tmp/none/x
pass for f in a b; do echo $f > out/$f; done
pass echo x > "$OUT"
deny if true; then cat .env; fi
pass git commit -m "$(cat <<'EOF'\ndocs: never run `git commit --no-verify`\nEOF\n)"
pass cat > README.md <<'EOF'\n```sh\nsource .env\n```\nEOF
pass git commit -m 'docs: explain `source .env`'
pass git commit -m "docs: explain \\`source .env\\`"
deny echo "$(grep -E '^(A|B)=' .env)"
deny echo "`cat .env`"
pass sudo rm -f /private/var/root/x
pass grep -n -A 3 '.env' README.md
pass rg -g '*.md' .env
pass rg -t ts '.env' src
pass grep -e .env -e .env.local README.md
deny grep -e TOKEN .env
pass jq --arg f .env '.x' a.json
deny jq -r .x mise.local.toml
deny # Don't run the hooks\ngit commit --no-verify -m 'x'
pass # load the vars (source .env) before the run\nls
pass ls # cat .env
deny echo a#b && cat .env
pass node <<'END-JS'\nconst a = 1; // cat .env\nEND-JS
pass cat <<\\EOF\ncat .env\nEOF
pass cat <<A <<B\ncat .env\nA\ncat .env\nB
pass cat <<'EOF'\r\ncat .env\r\nEOF\r\nls
deny bash <<'EOF'\ncat .env\nEOF
deny cat <<EOF > .vale.ini\nx\nEOF
deny cat <<'EOF'\nx\nEOF\ncat .env
pass echo $((1 << n))
deny rm .git/hooks/pre-commit
deny chmod -x .git/hooks/pre-commit
pass chmod +x build.sh
deny npx lefthook uninstall
deny timeout 60 git commit --no-verify -m x
deny sudo -u me cat .env
deny cd "$(git rev-parse --show-toplevel)" && echo x > .vale.ini
deny echo x > "$PWD/.vale.ini"
deny (cd docs && ls); echo x > .vale.ini
pass (cd /tmp && echo x > .vale.ini)
deny echo x >| .vale.ini
deny git rm .vale.ini
deny perl -0pi -e 's/a/b/' .vale.ini
pass perl -MList::Util=first -ne 'print' .vale.ini
deny yq -i '.a = 1' .rumdl.toml
pass sed -n 's/a/b/p' .vale.ini
pass arr=(a b); echo "${arr[@]}"
pass diff <(ls a) <(ls b)
pass case $x in a) echo 1 ;; esac
pass docker run --env-file .env app
CASES

# The names of the tools and fields of each agent. DIR is the project.
while read -r want agent event; do
  expect "${want}" "${agent}" "${event//DIR/${project}}"
done << 'EVENTS'
deny claude {"tool_name":"Edit","cwd":"DIR/sub","tool_input":{"file_path":"DIR/.vale.ini"}}
deny claude {"tool_name":"Write","cwd":"DIR","tool_input":{"file_path":"DIR/docs/a b.md"}}
deny claude {"tool_name":"Write","cwd":"DIR","tool_input":{"file_path":"DIR/.copier-answers.yml"}}
deny claude {"tool_name":"Write","cwd":"DIR","tool_input":{"file_path":"DIR/.vale/styles/Base/New.yml"}}
pass claude {"tool_name":"Write","cwd":"DIR","tool_input":{"file_path":"DIR/new/README.md"}}
pass claude {"tool_name":"Write","cwd":"DIR","tool_input":{"file_path":"/none/.vale.ini"}}
deny claude {"tool_name":"Read","cwd":"DIR","tool_input":{"file_path":"DIR/.env"}}
deny claude {"tool_name":"Grep","cwd":"DIR","tool_input":{"pattern":"x","path":"DIR/.mise.local.toml"}}
pass claude {"tool_name":"Grep","cwd":"DIR","tool_input":{"pattern":"x"}}
pass claude {"tool_name":"Read","cwd":"DIR","tool_input":{"file_path":"DIR/.env.example"}}
pass claude {"tool_name":"Read","cwd":"DIR","tool_input":{"file_path":"DIR/.env.sops.yaml"}}
pass claude {"tool_name":"Read","cwd":"DIR","tool_input":{"file_path":"DIR/.vale.ini"}}
deny codex {"tool_name":"Bash","cwd":"DIR/sub","tool_input":{"command":"echo x > ../.vale.ini"}}
deny codex {"tool_name":"apply_patch","cwd":"DIR","tool_input":{"command":"*** Begin Patch\n*** Update File: .vale.ini\n@@\n*** End Patch"}}
deny codex {"tool_name":"apply_patch","cwd":"DIR","tool_input":{"command":"*** Begin Patch\n*** Update File: a\n*** Move to: .vale.ini\n*** End Patch"}}
pass codex {"tool_name":"apply_patch","cwd":"DIR","tool_input":{"command":"*** Begin Patch\n*** Add File: a.md\n+*** see .vale.ini\n*** End Patch"}}
deny opencode {"tool":"shell","cwd":"DIR","input":{"command":"echo x > .vale.ini","workdir":"DIR"}}
deny opencode {"tool":"edit","cwd":"DIR","input":{"path":".vale.ini"}}
deny opencode {"tool":"read","cwd":"DIR","input":{"path":".env"}}
deny opencode {"tool":"patch","cwd":"DIR","input":{"patchText":"*** Delete File: .vale.ini"}}
pass opencode {"tool":"shell","cwd":"DIR","input":{"command":"echo x > .vale.ini","workdir":"DIR/sub"}}
deny claude {"tool_name":"Grep","cwd":"DIR","tool_input":{"pattern":"x","glob":".env"}}
deny claude {"tool_name":"Write","cwd":"DIR","tool_input":{"file_path":"DIR/.git/hooks/pre-commit"}}
pass opencode {"tool":"glob","cwd":"DIR","input":{"path":".env"}}
deny antigravity {"toolCall":{"name":"run_command","args":{"CommandLine":"cat DIR/.env"}}}
deny antigravity {"toolCall":{"name":"write_file","args":{"Path":"DIR/.vale.ini"}}}
pass antigravity {"toolCall":{"name":"read_file","args":{"Path":"DIR/README.md"}}}
EVENTS

# An older branch may have no guard: then every call passes.
mv "${project}/.config/agents" "${project}/away"
for agent in claude codex antigravity; do
  expect pass "${agent}" '{"tool_name":"Read","tool_input":{"file_path":".env"}}'
done
mv "${project}/away" "${project}/.config/agents"

# So does one whose jq fails, as the shim of mise in a folder without trust.
mkdir "${project}/bin"
printf '#!/bin/sh\nexit 1\n' > "${project}/bin/jq"
chmod +x "${project}/bin/jq"
event='{"tool_name":"Bash","tool_input":{"command":"cat .env"}}'
code=0
PATH=${project}/bin:${PATH} sh template/.config/agents/guard.sh claude <<< "${event}" 2> /dev/null || code=$?
if [[ ${code} != 0 ]]; then
  echo "lint:guard: exit code ${code} in place of 0 without a jq that runs" >&2
  failed=1
fi

# A crash of the guard blocks the call.
expect "exit code 5" claude '{"tool_name":'
expect deny antigravity '{"tool_name":'

exit "${failed}"
