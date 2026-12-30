#!/bin/sh
# Managed by the template: change it there. Runs `mise run check` after a turn
# that changed files. A failure goes back to the agent.

# The event is on stdin, the agent in $1. An error here ends the turn: only a
# failed check returns it.

# shellcheck disable=SC2016 # the programs of jq
# shellcheck disable=SC2312 # a command without an answer ends the turn
set -u

agent=$1
here=$(cd -P "${0%/*}/../.." && pwd)
limit=3 # returns in one turn

# Ends the turn, with a message to the person in $1.
finish() {
  if [ -n "${1-}" ] && [ "${agent}" != antigravity ]; then
    "${jq}" -cn --arg text "$1" '{systemMessage: $text}'
  else
    echo '{}'
  fi
  exit 0
}

# A hook may lack the PATH of mise.
PATH=${PATH}:${HOME}/.local/bin:/opt/homebrew/bin:/usr/local/bin
jq=$(command -v jq || (cd "${here}" && mise which jq 2> /dev/null) || true)
if [ -z "${jq}" ]; then finish; fi

# The fields of every agent. Antigravity also ends the turns of subagents, and
# those with a command still at work.
fields=$("${jq}" -r '
  (.session_id // .conversationId // "none" | gsub("[^A-Za-z0-9_-]"; "")),
  (.cwd // "."),
  (.stop_hook_active // .continuationActive // false),
  (.fullyIdle == false or (.rootConversationId // .conversationId) != .conversationId)
') || finish
{
  read -r session
  read -r cwd
  read -r again
  read -r busy
} << FIELDS
${fields}
FIELDS
if [ "${busy}" = true ]; then finish; fi

# The agent may work in another worktree than the one of its session.
root=$(git -C "${cwd}" rev-parse --show-toplevel 2> /dev/null) || root=${here}
if [ ! -f "${root}/.config/agents/check.sh" ]; then root=${here}; fi
cd "${root}" || finish

# Nothing to check: no change here and no commit that is only here.
changes=$(git status --porcelain) || finish
commits=$(git rev-list -n 1 HEAD --not --remotes 2> /dev/null)
if [ -z "${changes}${commits}" ]; then finish; fi

# The same files as at the last check: it would say the same again.
state=$(git rev-parse --git-path agents)
mkdir -p "${state}" || finish
tree=$({
  git rev-parse HEAD
  git diff HEAD || git ls-files --stage && git diff
  git ls-files -z --others --exclude-standard | xargs -0 -r cksum
} 2> /dev/null | git hash-object --stdin)
if [ "${tree}" = "$(cat "${state}/checked" 2> /dev/null)" ]; then finish; fi
command -v mise > /dev/null || finish

count=0
if [ "${again}" = true ]; then count=$(cat "${state}/${session}" 2> /dev/null || echo 0); fi
rm -f "${state}/${session}"
log=$(MISE_PROMPT=0 MISE_TASK_OUTPUT=summary mise run check < /dev/null 2>&1)
code=$?
# Only now: an interrupted check runs again after the next turn.
echo "${tree}" > "${state}/checked" || finish
if [ "${code}" = 0 ]; then finish; fi
if [ "${count}" -ge "${limit}" ]; then finish "mise run check still fails after ${limit} tries"; fi
echo $((count + 1)) > "${state}/${session}" || finish

decision=block
if [ "${agent}" = antigravity ]; then decision="continue"; fi
printf '%s\n' "${log}" | tail -n 60 | "${jq}" -Rsc --arg decision "${decision}" '{
  $decision,
  reason: ("`mise run check` fails. Fix the cause. If it is not from your change, say so and end the turn.\n\n" + .)
}'
