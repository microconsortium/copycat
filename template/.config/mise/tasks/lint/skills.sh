#!/usr/bin/env bash
#MISE description="Lint skills: each one declared in [skills] of .mise.toml"
#MISE tags=["offline"]

# Managed by the template: change it there. Every own skill has an entry in
# [skills] of .mise.toml. The template has its own config for that.
set -euo pipefail

dir=.agents/skills
config=.mise.toml
managed=.config/mise/managed.sha256
work=$(mktemp -d)
trap 'rm -rf "${work}"' EXIT
root=$(pwd -P)/
failed=0

fail() {
  printf 'lint:skills: %s\n' "$1" >&2
  failed=1
}

# entries <config> <out>: the names in [skills] of a config, in file order.
entries() {
  mise config explain --json --file "$1" < /dev/null > "${work}/keys.json"
  jq -r '.[] | select(.path[0] == "skills" and (.path | length) == 2) | .path[1]' "${work}/keys.json" > "$2"
}

# The mise configs of this repository: no global and no git-ignored ones, such
# as mise.local.toml.
mise config ls --json < /dev/null | jq -r '.[].path' > "${work}/paths"
awk -v root="${root}" 'index($0, root) == 1 { print substr($0, length(root) + 1) }' "${work}/paths" > "${work}/inside"
git check-ignore --stdin --non-matching --verbose < "${work}/inside" > "${work}/checked" || [[ $? -eq 1 ]]
awk -F '\t' '$1 == "::" { print $2 }' "${work}/checked" > "${work}/configs"

# The own skills: a tracked SKILL.md one level below .agents/skills.
git ls-files -z -- ":(glob)${dir}/*/SKILL.md" | tr '\0' '\n' | cut -d / -f 3 > "${work}/own"

# declare_skills <config>: adds each entry with its source and config. The
# source is a string or `source` of a table.
declare_skills() {
  entries "$1" "${work}/names"
  while IFS= read -r name; do
    key=$(jq -rn --arg name "${name}" 'if $name | test("^[A-Za-z0-9_-]+$") then $name else $name | tojson end')
    if jq -e --arg name "${name}" 'any(.[]; .path == ["skills", $name, "source"])' "${work}/keys.json" > /dev/null; then
      from=$(mise config get "skills.${key}.source" --file "$1" < /dev/null)
    elif jq -e --arg name "${name}" 'any(.[]; .path[0:2] == ["skills", $name] and (.path | length) > 2)' "${work}/keys.json" > /dev/null; then
      from=
    else
      from=$(mise config get "skills.${key}" --file "$1" < /dev/null)
    fi
    if awk -F '\t' -v name="${name}" '$1 == name { found = 1 } END { exit !found }' "${work}/declared"; then
      fail "$1: skill ${name}: the template has a skill of this name; rename yours"
    fi
    printf '%s\t%s\t%s\n' "${name}" "${from}" "$1" >> "${work}/declared"
  done < "${work}/names"
}

# The configs of the template come first: a project takes none of their names.
: > "${work}/declared"
while IFS= read -r rel; do
  [[ ${rel} != "${config}" ]] || continue
  if grep -Fqs -- "  ${rel}" "${managed}"; then
    declare_skills "${rel}"
  else
    entries "${rel}" "${work}/names"
    [[ ! -s "${work}/names" ]] || fail "${rel}: [skills] belongs to ${config}"
  fi
done < "${work}/configs"
if [[ -f ${config} ]]; then declare_skills "${config}"; fi

while IFS=$'\t' read -r name from file; do
  [[ ${from} == path:* ]] || continue
  want=${dir}/${name}
  path=$(printf '%s\n' "${from#path:}" | sed -e 's#/\./#/#g' -e 's#//*#/#g' -e 's#^\./##')
  if [[ ${path} != "${want}" ]]; then
    fail "${file}: skill ${name}: an own skill lives in ${want}; use source = \"path:${want}\""
  elif ! grep -Fqx -- "${name}" "${work}/own"; then
    fail "${file}: skill ${name}: ${want}/SKILL.md is not in git"
  fi
done < "${work}/declared"

while IFS= read -r name; do
  from=$(awk -F '\t' -v name="${name}" '$1 == name { print $2; exit }' "${work}/declared")
  if [[ -z ${from} ]]; then
    key=$(jq -rn --arg name "${name}" 'if $name | test("^[A-Za-z0-9_-]+$") then $name else $name | tojson end')
    fail "${dir}/${name}: no entry in [skills] of ${config}; add:"$'\n\n'"[skills.${key}]"$'\n'"source = \"path:${dir}/${name}\""$'\n'
  elif [[ ${from} != path:* ]]; then
    fail "${dir}/${name}: ${config} declares ${name} from ${from}; rename the own skill"
  fi
done < "${work}/own"

exit "${failed}"
