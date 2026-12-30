#!/usr/bin/env bash
# Managed by the template: change it there. The task bake of mise, whose
# arguments are in .config/mise/conf.d/bake.toml.
set -euo pipefail

buildx=docker-cli-plugin-docker-buildx
purpose=${usage_purpose:?}

if [[ ${usage_push:-false} == true && ${purpose} != release ]]; then
  echo "bake: --push works only with release" >&2
  exit 1
fi
scan=false
if [[ ${purpose} == scan ]]; then
  purpose=release
  scan=true
fi

# An update of copycat never creates this file: it belongs to the project.
if [[ ! -f docker-bake.hcl ]]; then
  echo "bake: no docker-bake.hcl: create it with images = {}" >&2
  exit 1
fi
if [[ ${purpose} == list ]]; then
  "${buildx}" bake --list=targets
  "${buildx}" bake --list=variables
  exit
fi

# Bake fails on a purpose that no image has, such as test. Here it is no error.
targets=$("${buildx}" bake --progress=quiet --list=type=targets,format=json)
if ! jq --exit-status --arg purpose "${purpose}" 'any(.name == $purpose)' <<< "${targets}" > /dev/null; then
  echo "bake: no image in docker-bake.hcl has the purpose ${purpose}" >&2
  exit
fi

images=${usage_image:-}
if [[ ${usage_affected:-false} == true ]]; then
  if [[ ! -f .config/mise/conf.d/workspace.toml ]]; then
    echo "bake: --affected needs a monorepo" >&2
    exit 1
  fi
  known=$(mise tasks graph --json | jq '[.projects[].root]')
  affected=$(mise run --affected --affected-json lint | jq '[.projects[].root]')
  plan=$("${buildx}" bake --progress=quiet --print --set '*.secret=' "${purpose}")
  # The folder of a Dockerfile is the project of its image. An image outside the
  # project graph of mise always builds.
  images=$(jq -r --argjson known "${known}" --argjson affected "${affected}" --arg end "-${purpose}" '
    [.target | to_entries[] | select(.key | endswith($end))
    | (.value.dockerfile | sub("/[^/]*$"; "")) as $root
    | select(($root | IN($affected[])) or ($root | IN($known[]) | not))
    | .key | rtrimstr($end)] | join(" ")' <<< "${plan}")
  if [[ -z ${images} ]]; then
    echo "bake: the changes reach no image" >&2
    exit
  fi
fi

# Bash 3.2 of macOS fails on an empty array. The names have no spaces: they are
# keys of `images`.
set --
for image in ${images}; do set -- "$@" "${image}-${purpose}"; done
if [[ $# -eq 0 ]]; then set -- "${purpose}"; fi
if [[ ${scan} == true && ${usage_print:-false} != true ]]; then
  exec bash .config/bake/scan.sh "$@"
fi
if [[ ${usage_push:-false} == true ]]; then set -- --push "$@"; fi
if [[ ${usage_print:-false} == true ]]; then set -- --print "$@"; fi
# A release is all or nothing: no image goes out while another one fails.
if [[ ${purpose} == release ]]; then
  mkdir -p dist
  set -- --jobs=defer-output --metadata-file dist/bake.json "$@"
fi
"${buildx}" bake "$@"
