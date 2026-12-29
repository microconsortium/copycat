#!/usr/bin/env bash
# Managed by the template: change it there. `mise run bake scan` builds the
# release images as <image>:scan. Trivy scans them.
set -euo pipefail

buildx=docker-cli-plugin-docker-buildx
plan=$("${buildx}" bake --progress=quiet --print --set '*.secret=' "$@")
# The names behind a group, such as release.
targets=$(jq -r '.group as $groups | $groups.default.targets[] | ($groups[.].targets // [.])[]' <<< "${plan}")

# Docker loads neither attestations nor an image of many platforms. The tag of
# a release stays as it is.
set -- --provenance=false --sbom=false --set '*.platform=' --set '*.output=type=docker'
for target in ${targets}; do
  set -- "$@" --set "${target}.tags=${target%-release}:scan"
done
# shellcheck disable=SC2086 # the names have no spaces
"${buildx}" bake "$@" ${targets}

# Trivy counts only vulnerabilities with a fix. Every image gets its report
# before a failure.
failed=0
for target in ${targets}; do
  trivy image \
    --scanners vuln,secret,misconfig --image-config-scanners misconfig,secret \
    --severity "${TRIVY_SEVERITY:-HIGH,CRITICAL}" --ignore-unfixed --exit-code 1 \
    --image-src docker --disable-telemetry --skip-version-check \
    "${target%-release}:scan" || failed=1
done
exit "${failed}"
