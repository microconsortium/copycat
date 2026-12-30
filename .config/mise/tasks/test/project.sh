#!/usr/bin/env bash
#MISE description="Create a project from the template and lint it"
#USAGE arg "[layout]" default="meta" {
#USAGE   choices "meta" "mono" "bake"
#USAGE }

# A task of copycat only: lint reads the template, this runs its hooks and
# tasks. The answers bring in every tool but gh.
set -euo pipefail

layout=${usage_layout:?}
changes=$(git status --porcelain)
if [[ -n ${changes} ]]; then
  echo "test:project: commit your changes first: it renders the last commit" >&2
  exit 1
fi

# With CI set, mise installs no git hooks. The project is one of a developer.
unset CI
# copycat limits uv to the Python of mise, which a project may lack.
unset UV_LINK_MODE UV_PYTHON_DOWNLOADS UV_PYTHON_PREFERENCE
# GitLab Runner sets this flag to true. Its name looks like a secret, so mise
# would mask every "true" in the output of the tasks.
unset FF_SECRET_RESOLVING_FAILS_IF_MISSING

work=$(mktemp -d)
trap 'rm -rf "${work}"' EXIT
export MISE_TRUSTED_CONFIG_PATHS=${work}
project=${work}/project

# As from a release. Without a tag, the version in the project ends with a hash,
# and typos may find a word in it.
git clone --quiet . "${work}/copycat"
git -C "${work}/copycat" tag v99.0.0

# A Dockerfile comes with its commands only for one language.
languages='[python,typescript,css]'
if [[ ${layout} == bake ]]; then languages='[typescript]'; fi
bake=true
if [[ ${layout} == meta ]]; then bake=false; fi
copier copy --quiet --defaults --trust \
  --data "${layout}=true" --data adr=true --data git_host=gitlab \
  --data renovate=true --data agent_workflow=true \
  --data "bake=${bake}" --data "languages=${languages}" \
  "${work}/copycat" "${project}"
# Only what differs from the locks of copycat is resolved anew. A monorepo keeps
# one lock in its root, where the graphs have another path.
if [[ ${layout} == mono ]]; then
  mkdir "${project}/.mise"
  sed 's|"locks/|".mise/locks/|' .config/mise/mise.lock > "${project}/mise.lock"
  cp -R .config/mise/locks "${project}/.mise/"
else
  cp .config/mise/mise.lock "${project}/.config/mise/"
  cp -R .config/mise/locks "${project}/.config/mise/"
fi
cd "${project}"

# sources <dir>: without a file of its language, a linter does not start.
sources() {
  mkdir -p "$1"
  cat > "$1/app.py" << 'FILE'
"""The greeting of the app."""


def greet(name: str) -> str:
    """Return the greeting for a name."""
    return f"Hello, {name}"
FILE
  cat > "$1/index.ts" << 'FILE'
export const greet = (name: string): string => `Hello, ${name}`;
FILE
  cat > "$1/index.test.ts" << 'FILE'
import { expect, test } from "bun:test";

import { greet } from "./index";

test("greets by name", () => {
  expect(greet("copycat")).toBe("Hello, copycat");
});
FILE
  cat > "$1/app.css" << 'FILE'
.app {
  display: grid;
}
FILE
}

# projects: a library of each language and a project that uses it. The last one
# has only a tool and tasks of mise.
projects() {
  local name
  mkdir -p packages/{lib,api}/src apps/{ui,web}/src packages/deploy
  sources packages/lib/src/acme_lib
  mv packages/lib/src/acme_lib/{index.ts,index.test.ts,app.css} apps/ui/src/
  mkdir packages/api/src/acme_api
  cat > packages/api/src/acme_api/app.py << 'FILE'
"""The greeting of the API."""

from acme_lib.app import greet


def welcome() -> str:
    """Return the greeting of the API."""
    return greet("api")
FILE
  for name in lib api; do
    echo "\"\"\"The package ${name}.\"\"\"" > "packages/${name}/src/acme_${name}/__init__.py"
    cat > "packages/${name}/pyproject.toml" << FILE
[project]
name = "acme-${name}"
version = "0.1.0"
requires-python = ">=3.14"
dependencies = []

[build-system]
requires = ["uv_build>=0.14,<0.15"]
build-backend = "uv_build"
FILE
    cat > "packages/${name}/.mise.toml" << FILE
[tasks.test]
run = "uv run --locked python -m acme_${name}.app"
FILE
  done
  sed -i.bak 's/^dependencies = \[\]/dependencies = ["acme-lib"]/' packages/api/pyproject.toml
  printf '\n[tool.uv.sources]\nacme-lib = { workspace = true }\n' >> packages/api/pyproject.toml
  sed -i.bak 's|^members = \[\]|members = ["packages/api", "packages/lib"]|' pyproject.toml
  rm pyproject.toml.bak packages/api/pyproject.toml.bak

  cat > apps/web/src/index.ts << 'FILE'
import { greet } from "@acme/ui";

import { loud } from "@/loud";

export const title = loud(greet("web"));
FILE
  cat > apps/web/src/index.test.ts << 'FILE'
import { expect, test } from "bun:test";

import { title } from "./index";

test("greets through the library", () => {
  expect(title).toBe("HELLO, WEB");
});
FILE
  cat > apps/web/src/loud.ts << 'FILE'
export const loud = (text: string): string => text.toUpperCase();
FILE
  for name in ui web; do
    cat > "apps/${name}/package.json" << FILE
{
  "name": "@acme/${name}",
  "version": "0.1.0",
  "private": true,
  "type": "module",
  "exports": "./src/index.ts"
}
FILE
    cat > "apps/${name}/tsconfig.json" << 'FILE'
{
  "$schema": "https://www.schemastore.org/tsconfig.json",
  "extends": "../../.config/typescript/base.json",
  "compilerOptions": {
    "paths": { "@/*": ["./src/*"] },
    "types": ["bun"]
  },
  "include": ["**/*"],
  "exclude": ["dist", "node_modules"]
}
FILE
    cat > "apps/${name}/.mise.toml" << 'FILE'
[tasks.test]
run = "bun test"
FILE
  done
  jq '.dependencies = { "@acme/ui": "workspace:*" }' apps/web/package.json > web.json
  mv web.json apps/web/package.json

  # Two images: only one of them has the library acme-lib.
  printf '# check=error=true\nFROM scratch AS dev\n' | tee packages/api/Dockerfile > apps/web/Dockerfile
  cat > docker-bake.hcl << 'FILE'
images = {
  api = { path = "packages/api", purposes = ["dev"] }
  web = { path = "apps/web", purposes = ["dev"] }
}
FILE

  cat > packages/deploy/.mise.toml << 'FILE'
[tools]
"aqua:jqlang/jq" = "1.7.1"

[tool_config]
locked = true

[tasks.lint]
run = "test \"$(jq --version)\" = jq-1.7.1"
FILE
}

if [[ ${layout} == mono ]]; then projects; else sources src; fi

# The steps of README.md for a new project.
mise lock
if [[ ${layout} == mono ]]; then mise install --monorepo; else mise install; fi
if [[ -f pyproject.toml ]]; then mise x -- uv lock; fi
mise x -- bun install
git config user.name copycat
git config user.email copycat@localhost
git add -A
git commit --quiet -m "chore: create the project from copycat"
git init --quiet --bare "${work}/origin.git"
git remote add origin "${work}/origin.git"
git push --quiet origin HEAD
mise run -c lint
# The fixers have flags of their own; a new project has nothing to fix.
mise run fmt
git diff --exit-code

if [[ ${layout} == mono ]]; then
  mise run '//...:test'
  # A change of the library reaches the project that uses it, and no other. In
  # CI, mise would take the commits of copycat from the variables of GitLab.
  export MISE_AFFECTED_BASE=HEAD MISE_AFFECTED_HEAD=HEAD
  echo >> packages/lib/src/acme_lib/app.py
  affected=$(mise run --affected --affected-uncommitted --affected-json test | jq -r '[.tasks[].name] | sort | join(" ")')
  if [[ ${affected} != "//packages/api:test //packages/lib:test" ]]; then
    echo "test:project: a change of packages/lib affects: ${affected}" >&2
    exit 1
  fi
  images=$(MISE_AFFECTED_UNCOMMITTED=1 mise run --output interleave bake dev --affected --print | jq -r '.target | keys | map(select(endswith("-dev"))) | join(" ")')
  if [[ ${images} != api-dev ]]; then
    echo "test:project: a change of packages/lib affects the images: ${images}" >&2
    exit 1
  fi
  # Without the check of base.hcl, Bake ignores a misspelled field.
  sed -i.bak 's/purposes/purpose/' docker-bake.hcl
  if found=$(mise run --no-deps --output interleave lint:bake 2>&1) || [[ ${found} != *api.purpose* ]]; then
    echo "test:project: lint:bake misses a misspelled field: ${found}" >&2
    exit 1
  fi
  # Each linter reads every name of a Dockerfile.
  printf 'FROM alpine\nCOPY . /\n' > apps/web/Dockerfile.prod
  git add apps/web/Dockerfile.prod
  for name in dockerfile-check dockerfile-pin droast hadolint; do
    if mise run --no-deps "lint:${name}" > /dev/null 2>&1; then
      echo "test:project: lint:${name} misses Dockerfile.prod" >&2
      exit 1
    fi
  done
fi
