# Development

How to run, test and operate this project. The rules are in `CONTRIBUTING.md`.
This file belongs to the project: `copier update` never changes it.

## Coding agents

Claude Code loads `mise` automatically via `.claude/settings.json` and
`.claude/hooks/mise-env.sh`. Other agents can use `mise mcp`. Or enable the
`mise` tools in their non-interactive shells on your machine:

- **`zsh` (`~/.zshenv`) or `bash` (`BASH_ENV`):** activate mise when an agent
  sets its environment marker; for `bash`, write `activate bash`:

  ```sh
  if [ -n "${AI_AGENT:-}${CODEX_SANDBOX:-}${CURSOR_AGENT:-}" ]; then
    eval "$(mise activate zsh)"
  fi
  ```

  If `mise` is not on `PATH` there, write its full path, such as
  `~/.local/bin/mise`. `mise hook-env` is not enough: a `cd` inside a command
  keeps the tools of the first folder.

- **Login shells (such as Codex):** add `"$HOME/.local/share/mise/shims"` to
  `PATH` in `~/.zprofile` or `~/.bash_profile`. Shims pass `[env]` only to the
  tools, not to the shell. They fail outside trusted projects.

See [mise coding agents](https://mise.jdx.dev/agents.html) for details.
