# Questions

What Copier asks when it creates a project, and how to answer. For a project
that you already have, see [Change an answer](answers.md).

## Project

| Question | Default | Gives the project |
| --- | --- | --- |
| `project_slug` | the name of the folder | the name of the repository: a-z, 0-9 and hyphens |
| `project_title` | the slug | the title of `README.md` and `CONTRIBUTING.md` |
| `project_description` | empty | the sentence under the title of `README.md` |
| `owner_team` | `@microconsortium` | who approves changes: the owner in `CODEOWNERS` |
| `license` | `Apache-2.0` | `Apache-2.0`, `MIT`, or `none` for no license file |
| `adr` | `false` | records of architecture decisions in `docs/adr/` |
| `meta` | `false` | a meta-repository, which clones other repositories |
| `mono` | `false` | a monorepo, which holds several projects |
| `bake` | `false` | container images, which Docker Bake builds |

- **A meta-repository** clones the others into `repos/` and runs their tasks.
  Each keeps its own history, rules and releases.
- **A monorepo** holds the projects itself, in `apps/` and `packages/`. They share
  the history, the lint and one lock. Each has its own tools and tasks.

Copier asks `mono` only without `meta`: mise has one lock layout for a root. The
shared lock of a monorepo would take the locks out of the clones. A repository in
`repos/` can be a monorepo.

With `bake`, `docker-bake.hcl` lists the images, and `mise run bake` builds them
for development. `mise run bake release` builds them for a registry. It needs
Docker. Each base image needs a digest: Renovate adds and updates it. Copier asks
`bake` only without `meta`.

## Git host and update bot

| Question | Default | Gives the project |
| --- | --- | --- |
| `git_host` | `none` | the tool and the rules of `gitlab` or `github` |
| `renovate` | `false` | a bot that updates versions every night |
| `renovate_updates` | both | what the bot updates: `template`, `dependencies` |
| `renovate_automerge` | `none` | what the bot merges by itself: `patch` or `minor` |
| `renovate_major` | `true` | merge requests for major versions |

`git_host` brings the command-line tool of the host and the rules of its merge
requests.

Copier asks `renovate` only with `gitlab`. The bot opens merge requests with new
versions in this repository. With `meta`, it also does so in the repositories of
`[bootstrap.repos]`.

- `renovate_updates`: `template` follows the releases of copycat, `dependencies`
  those of the project.
- `renovate_automerge`: the bot merges only once CI passes. `minor` includes the
  patches and the weekly lock files. Both include the patches of copycat.
- `renovate_major`: `false` keeps each major version in the Dependency Dashboard
  until a tick there.

The last two come up only when the bot updates the dependencies.

## Agents and languages

| Question | Default | Gives the project |
| --- | --- | --- |
| `agents` | all four | the config of each coding agent |
| `agent_workflow` | `false` | a process for the coding agents |
| `languages` | none | strict tools for each language |
| `python_version` | `3.14` | the Python of mise, `3.12` to `3.15` |

The agents are `claude-code`, `codex`, `opencode` and `antigravity`. Each one
gets a guard. It stops reads of secrets, edits of copycat's files and skipped git
hooks. `AGENTS.md` and the skills come with every answer.

With `agent_workflow`, a larger change starts with a spec and ends with a review:

- the `spec` skill asks about the task and writes the requirements to
  `docs/specs/`;
- the `pre-merge` skill runs the checks, gets a fresh review and tries the app;
- `mise run check` runs after each turn that changed files. A failure goes back to
  the agent, at most three times in a turn.

Say no when the team has a process of its own. Copier asks it only with an agent.

| Language | Tools |
| --- | --- |
| `python` | uv, Ruff, ty, complexipy, tach and deptry |
| `typescript` | Bun, Node.js, oxlint, tsc and knip |
| `css` | Bun, Node.js and Stylelint, for SCSS too |

Copier asks `python_version` only with `python`. The lock of mise pins the
patch. The answer is also the first `requires-python`.

## Hidden questions

Copier does not ask these and takes their defaults:

| Question | Default | Sets |
| --- | --- | --- |
| `line_length` | `120` | characters in a line, `80` to `200` |
| `release_age_hours` | `24` | hours before a new release, `0` to `168` |
| `comment_width` | `80` | characters in a comment line |
| `comment_lines` | `3` | lines in a run of line comments |
| `comment_block_lines` | `10` | lines in a block comment or docstring |
| `comment_words` | `25` | words in a comment paragraph |
| `comment_sentence_words` | `15` | words in a comment sentence |
| `markdown_sentence_words` | `15` | words in a sentence of Markdown |
| `markdown_paragraph_words` | `40` | words in a paragraph |
| `markdown_item_words` | `25` | words in a list item |
| `markdown_cell_words` | `12` | words in a table cell |
| `markdown_heading_width` | `40` | characters in a heading |
| `markdown_document_words` | `800` | words in a file |

- `line_length` holds for the editors, Ruff, oxfmt and the checks of Markdown,
  YAML, TOML and JSON.
- `release_age_hours` holds for mise, uv, Bun and Renovate. Most malicious
  releases are gone by then.
- The default of a `comment_*` or `markdown_*` limit is also its least value.

`--data` sets one, as in `--data line_length=100`. `--ask line_length` makes
Copier ask it, and `--ask 'comment_*'` all five.

Everything else comes with a strict value already set. The configs that belong
to you, such as `.ruff.toml` or `.oxlintrc.jsonc`, can override a rule. The rest
changes only in copycat.

## Create without questions

`--defaults` asks nothing, for scripts and coding agents. `--data` gives the
answers that differ:

```bash
uvx copier copy --trust --defaults --data 'languages=[python]' gl:microconsortium/copycat my-project
```

## Keep your own defaults

Answers that repeat in your projects go to the
[settings of Copier](https://copier.readthedocs.io/en/stable/settings/):

- on Linux, `~/.config/copier/settings.yml`;
- on macOS, `~/Library/Application Support/copier/settings.yml`.

```yaml
defaults:
  owner_team: "@my-team"
  git_host: gitlab
```

They replace the defaults of copycat in new projects.
