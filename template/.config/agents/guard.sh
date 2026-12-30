#!/bin/sh
# Managed by the template: change it there. Denies the tool calls that AGENTS.md
# forbids. It is a reminder, not a security boundary.

# The event is on stdin, the agent in $1. Exit code 2 denies the call, and
# stderr says why. Another error is a crash.
set -eu

agent=$1
here=$(cd -P "${0%/*}" && pwd)

# Antigravity takes a decision only as JSON.
allow() {
  if [ "${agent}" = antigravity ]; then echo '{}'; fi
  exit 0
}
deny() {
  if [ "${agent}" = antigravity ]; then
    printf '{"decision":"deny","reason":"guard: %s"}\n' "$1"
    exit 0
  fi
  printf 'guard: %s\n' "$1" >&2
  exit 2
}

# Without a jq that runs, every call passes. In a new clone, an agent has to run
# `mise trust` and `mise install` first.
off() {
  echo "guard: off without jq: run mise trust && mise install" >&2
  allow
}

# A hook may lack the PATH of mise.
PATH=${PATH}:${HOME}/.local/bin:/opt/homebrew/bin:/usr/local/bin
jq=$(command -v jq || (cd "${here}" && mise which jq 2> /dev/null) || true)
if [ -z "${jq}" ]; then off; fi

# Finds a path after its hash and two spaces.
# shellcheck disable=SC2016 # a program of awk
listed='substr($0, 67) == ENVIRON["path"] { found = 1 } END { exit !found }'

# deny_managed <path>: a file of the template, by the hashes of its project. A
# clone in repos/ and a worktree have their own list.
deny_managed() {
  dir=${1%/*}
  rest=${1##*/}
  while [ ! -d "${dir}/" ]; do
    rest=${dir##*/}/${rest}
    dir=${dir%/*}
  done
  # No file of the project is in a folder that this user cannot enter.
  dir=$(cd -P "${dir}/" 2> /dev/null && pwd) || return 0
  while [ ! -f "${dir}/.config/mise/managed.sha256" ]; do
    if [ -e "${dir}/.git" ] || [ "${dir:-/}" = / ]; then return 0; fi
    rest=${dir##*/}/${rest}
    dir=${dir%/*}
  done
  list=${dir}/.config/mise/managed.sha256
  case ${rest} in
    # These have no hash in the list.
    .copier-answers.yml | .config/mise/managed.sha256 | .vale/styles/Base/*) ;;
    *) path=${rest} awk "${listed}" "${list}" || return 0 ;;
  esac
  deny "the template owns ${rest}: change it in the template, then run copier update"
}

deny_secret() {
  case ${1##*/} in
    .env.example | .env.sops.*) ;;
    .env | .env.* | '.env*' | *.local.toml)
      deny "${1##*/} holds secrets: .env.example has the names of the variables"
      ;;
    *) ;;
  esac
}

# A shim of mise is there but fails in a folder without trust.
found=$("${jq}" -r -f "${here}/guard.jq") || {
  code=$?
  "${jq}" -n . > /dev/null 2>&1 || off
  exit "${code}"
}
cwd=${PWD}
outer=${PWD}
tab=$(printf '\t')
while IFS=${tab} read -r rule path; do
  case ${path} in
    /*) ;;
    "~"/*) path=${HOME}/${path#*/} ;;
    *) path=${cwd}/${path} ;;
  esac
  case ${rule} in
    cd) cwd=${path} ;;
    open) outer=${cwd} ;;
    close) cwd=${outer} ;;
    hooks) deny "never bypass a git hook: fix what it reports" ;;
    read) deny_secret "${path}" ;;
    write)
      case ${path} in
        */.git/hooks/*) deny "never bypass a git hook: fix what it reports" ;;
        *) deny_managed "${path}" ;;
      esac
      ;;
    *) ;; # no rule touches the call
  esac
done << FOUND
${found}
FOUND
allow
