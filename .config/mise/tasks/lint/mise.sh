#!/usr/bin/env bash
#MISE description="Lint the tasks and config keys of mise with mise"
#MISE tags=["offline"]

# Managed by the template: change it there. Lint the tasks and config keys of
# mise in this repository. Warnings fail, as in every lint task.
set -euo pipefail

work=$(mktemp -d)
trap 'rm -rf "${work}"' EXIT
root=$(pwd -P)/
failed=0

# mise_json <out> <args>: mise prints JSON even when it exits 1 for errors. Its
# own messages show only without JSON.
mise_json() {
  local out=$1 status=0
  shift
  mise "$@" < /dev/null > "${out}" 2> "${work}/stderr" || status=$?
  if [[ ${status} -gt 1 ]] || ! jq -e . "${out}" > /dev/null 2>&1; then
    echo "lint:mise: mise $* gave no JSON:" >&2
    cat "${work}/stderr" >&2
    exit 1
  fi
}

# ours <in> <out> <dir>: the paths of <in> in <dir>, from the root. It skips
# git-ignored ones.
ours() {
  local prefix=$3/
  [[ $3 != . ]] || prefix=
  awk -v root="${root}" -v dir="${root}${prefix}" \
    'index($0, dir) == 1 { print substr($0, length(root) + 1) }' "$1" > "${work}/inside"
  git check-ignore --stdin --non-matching --verbose < "${work}/inside" > "${work}/checked" || [[ $? -eq 1 ]]
  awk -F '\t' '$1 == "::" { print $2 }' "${work}/checked" > "$2"
}

# report <file>: its lines are findings.
report() {
  if [[ -s $1 ]]; then
    cat "$1" >&2
    failed=1
  fi
}

# lint_configs <dir>: the tasks and keys that the configs in <dir> declare.
# mise validates a task only from the folder of its project.
lint_configs() {
  local dir=$1 names=() name path
  mise_json "${work}/tasks.json" -C "${dir}" tasks ls --hidden --json
  jq -r '.[] | select(.global | not) | .source' "${work}/tasks.json" | sort -u > "${work}/sources"
  ours "${work}/sources" "${work}/our-sources" "${dir}"
  jq -r --arg root "${root}" --rawfile ours "${work}/our-sources" '
    ($ours | split("\n")) as $ours
    | .[] | select((.global | not) and (.source | ltrimstr($root) | IN($ours[]))) | .name
  ' "${work}/tasks.json" > "${work}/names"

  while IFS= read -r name; do
    names+=("${name}")
  done < "${work}/names"
  if [[ ${#names[@]} -gt 0 ]]; then
    mise_json "${work}/validate.json" -C "${dir}" tasks validate --json "${names[@]}"
    jq -r '.issues[] | "lint:mise: task \(.task): \(.message) [\(.category)]"
      + (if .details then ": \(.details)" else "" end)' "${work}/validate.json" > "${work}/issues"
    report "${work}/issues"
  fi

  mise_json "${work}/configs.json" -C "${dir}" config ls --json
  jq -r '.[].path' "${work}/configs.json" > "${work}/configs"
  ours "${work}/configs" "${work}/our-configs" "${dir}"
  while IFS= read -r path; do
    mise_json "${work}/keys.json" config explain --json --file "${path}"
    jq -r --arg path "${path}" '.[] | select(.known and (.deprecated | not) | not)
      | "lint:mise: \($path):\(.line): \(.key) "
      + (if .known then "is deprecated" else "is not a key mise reads" end)
      + (if .suggestion then "; did you mean \(.suggestion)?" else "" end)' "${work}/keys.json" > "${work}/keys"
    report "${work}/keys"
  done < "${work}/our-configs"
}

finding() {
  printf 'lint:mise: %s\n' "$1" >&2
  failed=1
}

# value <key> <config>: sets `value` to a key of one config, or to nothing.
value() {
  value=$(mise config get "$1" --file "$2" < /dev/null 2> /dev/null) || value=
}

# With the answer mono of Copier, the repository is a monorepo. Without these
# keys, mise reads other locks and warns about every tool.
mono=0
if [[ -f .config/mise/conf.d/workspace.toml ]]; then
  mono=1
  value monorepo_root .mise.toml
  [[ ${value} == true ]] || finding ".mise.toml: set monorepo_root = true"
  value monorepo.lockfile .mise.toml
  [[ ${value} == true ]] || finding ".mise.toml: set lockfile = true in [monorepo]"
  [[ ${failed} -eq 0 ]] || exit 1
fi

lint_configs .
[[ ${mono} -eq 1 ]] || exit "${failed}"

value monorepo.config_roots .mise.toml
printf '%s\n' "${value:-[]}" > "${work}/roots"

# The folders with a tracked config, and those of them that config_roots takes.
git ls-files -- ':(glob)*/**/.mise.toml' ':(glob)*/**/mise.toml' > "${work}/project-configs"
sed 's#/[^/]*$##' "${work}/project-configs" | sort -u > "${work}/dirs"
jq -Rr --slurpfile roots "${work}/roots" '
  . as $dir | select(any($roots[][]; . as $glob
    | $dir | test("^" + ($glob | gsub("[.]"; "[.]") | gsub("[*]"; "[^/]*")) + "$")))
' "${work}/dirs" > "${work}/projects"

# A folder above a project adds to it, and one inside belongs to it.
while IFS= read -r dir; do
  awk -v dir="${dir}/" 'index($0 "/", dir) == 1 || index(dir, $0 "/") == 1 { found = 1 } END { exit !found }' \
    "${work}/projects" || finding "${dir} is in no config_roots of .mise.toml: mise does not see its tasks"
done < "${work}/dirs"

while IFS= read -r dir; do
  lint_configs "${dir}"
done < "${work}/projects"

# The policy of base.toml holds only for the root. A project without its own
# writes a new version to mise.lock when a task runs.
while IFS= read -r path; do
  value tools "${path}"
  [[ -n ${value} ]] || continue
  value tool_config.locked "${path}"
  [[ ${value} == true ]] || finding "${path}: with [tools], set locked = true in [tool_config]"
done < "${work}/project-configs"

# The lint and fmt of every project run with those of the root.
mise_json "${work}/all.json" tasks ls --all --hidden --json
for task in lint fmt; do
  mise tasks deps --hidden "//:${task}" < /dev/null | awk '{ print $NF }' | sort -u > "${work}/reached"
  jq -r --arg task "${task}" '.[].name | select(endswith(":" + $task) and (startswith("//:") | not)
    and (ltrimstr("//") | split(":") | length == 2))' "${work}/all.json" > "${work}/wanted"
  while IFS= read -r name; do
    grep -Fqx -- "${name}" "${work}/reached" ||
      finding "${name} does not run with //:${task}: add its folder to ${task}:projects in .mise.toml"
  done < "${work}/wanted"
done

exit "${failed}"
