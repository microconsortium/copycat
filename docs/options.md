# Options

A new setting is a question, a config of copycat or one of the project. How to add a
question to `copier.yml`: [CONTRIBUTING.md](../CONTRIBUTING.md#options).

## Choose the place

A question costs every user a decision. Its answer stays in the project, where a
new default of copycat cannot reach it. A change of a managed file does.

Take the first place that fits:

1. **Derive it** when other data gives it, as the folder gives `project_slug`.
2. **Ask** when it describes the project or picks its files, as `license` does.
3. **Set it in a managed base** when the tool can extend a config, like Ruff. The
   project overrides it in its own file.
4. **Set it in a seed** when the tool reads only one file, as ty does. The
   project owns the value from then on.
5. **Hide the question** with `ask: false`, as `line_length`. Then managed files
   need the value, and the project cannot override it.

A condition that many files test is a computed question with `when: false`, as
`has_python`. `_exclude` cannot use it. An update applies the list to the old
version too, which may not compute it.

## Share a value between tools

The configs of several tools repeat these settings. An answer sets the ones that
a project may change, so the tools cannot disagree:

| Setting | Where | Set by |
| --- | --- | --- |
| line length | `.editorconfig`, Ruff, rumdl, ryl, tombi, oxfmt | `line_length` |
| comment limits | the Vale rules, `AGENTS.md`, `CONTRIBUTING.md` | `comment_*` |
| Markdown limits | the Vale rules, `CONTRIBUTING.md` | `markdown_*` |
| age of a new release | `release-age.toml` of mise, `uv.toml`, `bunfig.toml`, `base.json5` of Renovate | `release_age_hours` |
| Python version | `python-version.toml` of mise, `pyproject.toml`; from there Ruff, ty and uv | `python_version` |
| indent of 2 spaces | `.editorconfig`, ryl, yamlfmt, tombi, oxfmt, shfmt | copycat, fixed |
| double quotes | ryl, tombi, Ruff, oxfmt | copycat, fixed |
| LF line ends | `.editorconfig`, `.gitattributes`, yamlfmt, tombi, oxfmt, Ruff | copycat, fixed |

Such a setting is a question only if copycat passes lint with every allowed value.

- `lint:manifest` checks both ends of `line_length` and `release_age_hours`;
- `test:project` runs Vale at the least limits, which are the defaults.

The fixed ones fail this. The YAML and TOML of copycat fail with 4 spaces, single quotes
or CRLF.

## Choose the value

Set the strictest value that stays practical. A project relaxes a rule in its
own file.

Rules and thresholds of a tool are never a visible question. Nor is a strict or
a relaxed profile: it would double the renders to test.

Code from before copycat keeps the strict rules too. It records what fails today and
fixes it over time. [The template](../template/CONTRIBUTING.md.jinja) has a
section for each language, such as `Python code from before copycat`.
