#!/usr/bin/env bash
#MISE description="Lint the check after a turn by its cases"
#MISE tags=["offline"]
#MISE sources=["{template/.config/agents,.config/mise/tasks/lint}/check.sh"]
#MISE outputs=[]
#MISE cache={ enabled = true }

# A task of copycat only. It ends turns in a project whose `mise run check`
# fails while the file `broken` exists.
set -euo pipefail

# In a linked worktree, git gives hooks GIT_DIR, which would hide the project.
git_vars=$(git rev-parse --local-env-vars)
while IFS= read -r name; do unset "${name}"; done <<< "${git_vars}"

work=$(mktemp -d)
trap 'rm -rf "${work}"' EXIT
project=${work}/project
mkdir -p "${project}/.config/agents" "${work}/bin"
cp template/.config/agents/check.sh "${project}/.config/agents/"
# The runs of the check leave a line each in the log.
printf '#!/bin/sh\necho run >> "%s/log"\n[ ! -e broken ] || { echo "it is broken"; exit 1; }\n' "${work}" > "${work}/bin/mise"
chmod +x "${work}/bin/mise"
PATH=${work}/bin:${PATH}
git init --quiet --bare "${work}/origin"
git init --quiet "${project}"
cd "${project}"
git config user.name test
git config user.email test@example.com
git remote add origin "${work}/origin"
git add .
git commit --quiet --message start
git push --quiet origin HEAD
failed=0

# turn <agent> <again> <runs> <answer> <case>: ends a turn. `again` says that
# the check returned it before; `answer` is a key and value of the JSON.
turn() {
  local agent=$1 again=$2 runs=$3 want=$4 name=$5 out got ran
  : > "${work}/log"
  out=$(jq -cn --arg cwd "${PWD}" --argjson again "${again}" \
    '{session_id: "s", $cwd, stop_hook_active: $again}' | sh .config/agents/check.sh "${agent}")
  got=$(jq -r 'if .decision then "decision=" + .decision else keys[0] // "none" end' <<< "${out}")
  ran=$(wc -l < "${work}/log")
  if [[ ${got} != "${want}" || $((ran)) != "${runs}" ]]; then
    echo "lint:check: ${name}: ${got} after $((ran)) runs in place of ${want} after ${runs}: ${out}" >&2
    failed=1
  fi
}

turn claude false 0 none "no change"
echo 1 > file
turn claude false 1 none "a change that passes"
turn claude false 0 none "the same files again"
cp "${work}/bin/mise" "${work}/mise"
# The hook dies before its check ends, as after a timeout.
cat > "${work}/bin/mise" << FILE
#!/bin/sh
kill -9 "\$(cat "${work}/pid")"
FILE
echo 1 > broken
(sh -c 'echo "$$" > "$1"; exec sh .config/agents/check.sh claude' _ "${work}/pid" <<< '{}' || true) > /dev/null 2>&1
cp "${work}/mise" "${work}/bin/mise"
turn claude false 1 decision=block "a failure"
turn claude true 0 none "the agent changed nothing"
echo 2 > broken
turn codex true 1 decision=block "a second failure"
echo 3 > broken
turn opencode true 1 decision=block "a third failure"
echo 4 > broken
turn claude true 1 systemMessage "a fourth failure"
echo 5 > broken
turn antigravity false 1 decision=continue "a failure in a new turn"
rm broken
git add file
git commit --quiet --message change
turn claude true 1 none "a commit that is only here"
git push --quiet origin HEAD
turn claude false 0 none "a pushed commit"

# Antigravity: a subagent, and a turn with a command still at work.
echo 6 > broken
for event in '{"conversationId":"a","rootConversationId":"b"}' '{"conversationId":"a","fullyIdle":false}'; do
  out=$(sh .config/agents/check.sh antigravity <<< "${event}")
  if [[ ${out} != '{}' ]]; then
    echo "lint:check: ${out} in place of {}: ${event}" >&2
    failed=1
  fi
done

# A project before its first commit.
git init --quiet "${work}/new"
mkdir -p "${work}/new/.config"
cp -R .config/agents "${work}/new/.config/"
cd "${work}/new"
echo 1 > file
git add .
turn claude false 1 none "files without a commit"
echo 2 > file
turn claude false 1 none "a change of a staged file"
turn claude false 0 none "the same staged files again"

exit "${failed}"
