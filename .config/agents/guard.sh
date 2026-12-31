#!/bin/sh
# Managed by the template: change it there. Denies the tool calls that AGENTS.md
# forbids. It is a reminder, not a security boundary.

# The event is on stdin, the agent in $1. Exit code 2 denies the call. The
# reason goes to stderr. Antigravity takes only JSON.
set -eu

allow() {
  if [ "${agent}" = antigravity ]; then echo '{}'; fi
  exit 0
}
deny() {
  if [ "${agent}" = antigravity ]; then
    printf '{"decision":"deny","reason":"guard: %s"}\n' "$1"
    exit 0
  fi
  echo "guard: $1" >&2
  exit 2
}

agent=$1
list=.config/mise/managed.sha256
# A hook may lack the PATH of mise. Without jq, every call passes: a new clone
# needs `mise install` first.
PATH=${PATH}:${HOME}/.local/bin:/opt/homebrew/bin:/usr/local/bin
jq=$(command -v jq || (cd "${0%/*}" && mise which jq 2> /dev/null) || true)
if ! "${jq:-false}" -n 1 > /dev/null 2>&1; then
  echo "guard: off without jq: run mise trust && mise install" >&2
  allow
fi

found=$("${jq}" -r -f "${0%/*}/guard.jq")
while IFS= read -r path; do
  case ${path} in
    hooks) deny "never bypass a git hook: fix what it reports" ;;
    secret) deny "the file holds secrets: .env.example has the names of the variables" ;;
    /*) ;;
    *) continue ;;
  esac
  # A clone in repos/ and a worktree have their own list.
  root=${path%/*}
  while [ -n "${root}" ] && [ ! -f "${root}/${list}" ]; do
    root=${root%/*}
  done
  if [ -z "${root}" ]; then continue; fi
  file=${path#"${root}"/}
  case ${file} in
    # These have no hash in the list.
    .copier-answers.yml | "${list}" | .vale/styles/Base/*) ;;
    *)
      files=$(cut -c 67- "${root}/${list}")
      echo "${files}" | grep -qxF -e "${file}" || continue
      ;;
  esac
  deny "the template owns ${file}: change it in the template, then run copier update"
done << FOUND
${found}
FOUND
allow
