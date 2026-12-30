# copycat

![copycat by microconsortium](docs/brand/svg/copycat-readme-banner.svg)

AI-native project foundation by microconsortium: the harness for reliable coding
agents. It brings AGENTS.md, skills, linters and git hooks to every stack.

copycat is a project template for any language. One command creates a repository
with everything it needs before the first line of code. From then on, checks
guard every commit. One more command brings in each new version of copycat.

```mermaid
flowchart LR
    copycat[copycat] -- create --> project[Your project]
    project -- commit --> checks{Checks}
    checks -- pass --> history[(Git history)]
    copycat -. update .-> project
```

## What you get

- **Rules for coding agents.** `AGENTS.md` and skills tell every agent how to
  work in the project.
- **Tools for coding agents.** A config gives them to Claude Code, Codex and
  OpenCode: you choose which agents.
- **A guard for coding agents.** It stops reads of secrets, edits of copycat's
  files and skipped git hooks.
- **Checks before every commit.** Git hooks check the formatting, the spelling,
  secrets and the commit message. A push also checks the prose and the links.
- **The same tools for everyone.** mise installs every tool in the version the
  project pins, on every machine.
- **Rules for people.** Contribution and security rules, code owners, a license
  and editor settings.
- **Updates that keep your work.** A new version of copycat changes only what
  belongs to copycat.

## Quick start

copycat runs on macOS and Linux; on Windows, use WSL.

### Install three programs

| Program | What it does |
| --- | --- |
| [git](https://git-scm.com/downloads) | keeps the history of the project |
| [uv](https://docs.astral.sh/uv/getting-started/installation/) | runs Copier, the program that creates a project from a template |
| [mise](https://mise.jdx.dev/getting-started.html) | installs the other tools of the project in their pinned versions |

With [Homebrew](https://brew.sh): `brew install git uv mise`.

### Create the project

```bash
uvx copier copy --trust gl:microconsortium/copycat my-project
```

Copier asks the [questions](docs/questions.md) about the project: Enter keeps
the default. `--trust` lets copycat run `git init` in the new folder.

### Install the tools

```bash
cd my-project
mise trust
mise lock
mise install
```

- `mise trust` lets mise read the settings of the folder.
- `mise lock` records the version and the checksum of every tool. The first time,
  it downloads them and takes several minutes.
- `mise install` installs the tools and the git hooks.

If `mise lock` says that a dependency graph is unavailable, run it again after
`mise install`.

### Make the first commit

```bash
git add -A
git commit -m "chore: create the project from copycat"
```

The git hooks check the commit: once it passes, the project is ready. Every
commit message follows the [rules](CONTRIBUTING.md#commit-messages), as in
`type: what the change does`.

If a step fails, `mise doctor project` names what is missing and the command
that fixes it.

## Give a task to an agent

copycat brings the rules, the tools and the checks. Skills add a way of work,
here from [mattpocock/skills](https://github.com/mattpocock/skills). Read a skill
before you add it: agents act on its instructions.

```bash
mise skills add github:mattpocock/skills \
  skills/productivity/{grill-me,grilling} \
  skills/engineering/{implement,tdd,code-review}
mise run fmt
git add .mise.toml mise.lock
git commit -m "chore: add skills for the agents"
```

Then three messages finish a task, as in Claude Code:

| You write | The agent | copycat gives |
| --- | --- | --- |
| `/grill-me Add a page with the list of orders` | asks until the task is clear | the rules in `AGENTS.md` |
| `/implement What we agreed, on a new branch` | writes, tests, reviews and commits the code | the guard and the git hooks |
| `Open a merge request` | pushes and describes the change | `glab` or `gh`, and the `lint` job of GitLab |

## Everyday commands

| To | Run |
| --- | --- |
| check the whole project | `mise run lint` |
| fix what the tools can fix by themselves | `mise run fmt` |
| find what is missing in the setup | `mise doctor project` |

## Update a project

```bash
mise x -- copier update --defaults --trust --conflict rej
mise lock
mise install
```

Copier brings in the new versions of copycat and keeps your answers. `mise lock` and
`mise install` then set up the tools of the new version. What each version
changes: [releases](https://gitlab.com/microconsortium/copycat/-/releases).

A change that clashes with your edits goes to a `.rej` file beside its file.
Apply it by hand and delete the `.rej` file. The hooks reject a commit while one
is left.

| Files | Who changes them |
| --- | --- |
| with the line `Managed by the template: change it there` or in `.config/mise/managed.sha256` | only [copycat](CONTRIBUTING.md): the hooks reject edits here |
| `AGENTS.md`, `CONTRIBUTING.md`, `CODEOWNERS` | both: you write only under the `Project` heading |
| the rest, such as `README.md` and `.mise.toml` | you: an update never overwrites them |

Only Copier changes `.copier-answers.yml`. The details:
[file ownership](CONTRIBUTING.md#file-ownership).

## Questions

Copier asks about the license, the git host, the coding agents, the languages
and more:

- [Questions](docs/questions.md): what each one gives the project, and how to
  answer without a prompt.
- [Change an answer](docs/answers.md): what to do by hand in a project that you
  already have.

## Learn more

- [CONTRIBUTING.md](CONTRIBUTING.md): how to change copycat and its checks.
- [Releases](docs/releases.md): how copycat numbers and publishes its versions.
- [Architecture decisions](docs/adr/README.md): why copycat works the way it does.
- [DEVELOPMENT.md](DEVELOPMENT.md): how to give the tools to other coding
  agents.
- [SECURITY.md](SECURITY.md): how to report a vulnerability.
- [Issues](https://gitlab.com/microconsortium/copycat/-/issues): questions, bugs and
  ideas.
- [Apache-2.0](LICENSE): the license of copycat.
