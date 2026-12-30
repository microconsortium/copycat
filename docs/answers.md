# Change an answer

How to change an answer of a project that you already have. What each question
means: [Questions](questions.md).

Add `--data` to the [update](../README.md#update-a-project):

```bash
mise x -- copier update --defaults --trust --conflict rej --data license=MIT
```

An update keeps the answers a project already has. Only an answer that the new
version rejects goes back to the default. An example is an owner without `@`:
look at the diff of `.copier-answers.yml`.

## Answers that need a recopy

An update never creates the files that are yours: only a recopy does. These
answers need one:

- `adr=true`;
- `mono=true`;
- `bake=true`, for `docker-bake.hcl`;
- `git_host=gitlab`, for `.gitlab-ci.yml`;
- an agent that you add to `agents`;
- a language that you add to `languages`.

```bash
mise x -- copier recopy --overwrite --defaults --trust --data adr=true
```

A recopy overwrites your files too, such as `README.md`. Commit first. Then
`git diff` shows them, and `git restore <file>` brings yours back.

## Architecture decisions

`adr=true` creates `docs/adr/`. `adr=false` keeps the folder: delete it by hand
if the records should go.

## Line length

After a new `line_length`, `mise run fmt` rewraps your files. Long lines of YAML
are by hand.

## Age of a new release

A new `release_age_hours` reaches only mise by itself. `uv.toml` and
`bunfig.toml` are yours: change the time there by hand, then run `uv lock`.

A Python project from before `uv.toml` creates it with one line,
`exclude-newer = "24 hours"`.

With more than 24 hours, the first `bun install` can refuse a fresh package of
copycat. Run it once with `--minimum-release-age 86400`: `bun.lock` keeps the
version.

## Meta-repository

`meta=true` needs your repositories in `[bootstrap.repos]` of `.mise.toml`,
added by hand.

## Monorepo

`mono=true` needs a recopy. It writes the list of the projects to `.mise.toml`
and makes workspaces of the language manifests. Take your lines back from
`git diff`. Then:

1. Move the code to a project in `apps/` or `packages/`, as `Projects` in
   `CONTRIBUTING.md` of the project says.
2. Run `mise lock` and delete `.config/mise/mise.lock` and `.config/mise/locks/`:
   every tool is now in the `mise.lock` of the root.

It also needs `meta=false`: a repository is one or the other.

## Update bot

`renovate=true` needs two steps by hand:

1. Add `.config/gitlab/base.yml` to the `include` of your `.gitlab-ci.yml`.
2. Create the accounts and the schedule of `Update bot` in `CONTRIBUTING.md` of
   the project.

| You want | Turn it on in |
| --- | --- |
| a bot for one repository | that repository |
| one bot for a group | the meta-repository, with `meta=true` |
| one bot, apart from the public repositories | a private meta-repository |

### What the bot updates

`renovate_updates=[dependencies]` stops the releases of copycat. The lint tools and
the bot come with them, so update by hand. `[template]` stops the rest.

The next run closes the untouched merge requests of what you turned off. With
`meta=true`, this holds for every repository of the bot.

### What the bot merges

`renovate_automerge=patch` or `minor` needs tests in the pipeline. Every
repository of the bot also needs two settings of GitLab. They are under
`Update bot` in `CONTRIBUTING.md` of the project.

Patches of copycat merge too: they need no manual work. Its other releases and
major versions always wait for a person. So do minor ones before 1.0.

## Agents

`agents=[claude-code]` names every agent to keep. The update deletes what copycat
owns of the others, such as `.claude/settings.json`. The rest is yours, so
delete it by hand:

- `.codex/config.toml` of Codex;
- `opencode.json` of OpenCode;
- `.mcp.json` and what is left in `.claude/` of Claude Code.

A new agent needs a recopy, which also adds the lines of Claude Code to
`.gitignore`:

```bash
mise x -- copier recopy --overwrite --defaults --trust --data 'agents=[claude-code,codex]'
```

## Agent workflow

`agent_workflow=true` needs only an update. Then `mise install` links the skills,
and `Agent workflow` in `CONTRIBUTING.md` of the project shows how to add your
tests. With Codex, type `/hooks` and trust the new hook.

These skills of [mattpocock/skills](https://github.com/mattpocock/skills) go well
with it: `tdd`, `diagnosing-bugs` and `domain-modeling`. Read a skill first, then
add it with `mise skills add`.

`agent_workflow=false` deletes the skills and the check. Your specs in
`docs/specs/` stay.

## Python version

`python_version=3.15` reaches only mise by itself. `requires-python` and the
images are yours: follow `Python version` in `CONTRIBUTING.md` of the project.

## Languages

A new language needs a recopy. Name every language in the answer:

```bash
mise x -- copier recopy --overwrite --defaults --trust --data 'languages=[typescript,css]'
```

Do you have code already? `CONTRIBUTING.md` of the project has a section per
language, such as `Python code from before copycat`.

### Python

The recopy creates `pyproject.toml`, `.ruff.toml`, `ty.toml`, `uv.toml`,
`.complexipy.toml` and `tach.toml`. It also adds the Python lines of
`.gitignore`. Add `python_version` to the command if it is not `3.14`. Then
`uv lock` writes the first `uv.lock`.

### TypeScript

The recopy creates `package.json`, `tsconfig.json`, `bunfig.toml`,
`.oxlintrc.jsonc` and `.knip.jsonc`. It also adds the Bun and Node.js lines of
`.mise.toml`.

It overwrites the ones you have: take your packages and options back from
`git diff`. Then `mise lock` and `bun install` write the locks.

### CSS

The recopy creates `.stylelintrc.yml`. Without `typescript`, it also creates
`package.json`, `bunfig.toml` and the Bun and Node.js lines of `.mise.toml`.

In a project that has them, take yours back from `git diff` and add the linter:

```bash
bun add --dev postcss-scss stylelint stylelint-scss
```

Then `mise lock` and `bun install` write the locks.
