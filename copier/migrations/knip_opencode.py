"""Let knip pass the plugins of OpenCode, which no code imports.

The config of knip belongs to the project. Without this line, knip reports the
plugins as unused files.
"""

import sys
from pathlib import Path

CONFIG = Path(".knip.jsonc")
PLUGINS = Path(".opencode/plugins")
LINES = """\
  // OpenCode loads its plugins, and no code imports them.
  "ignoreFiles": [".opencode/plugins/*.js"],
"""


def main() -> None:
    if not CONFIG.is_file() or not PLUGINS.is_dir():
        return
    old = CONFIG.read_bytes().decode()
    if PLUGINS.as_posix() in old:
        return
    body, brace, rest = old.rpartition("\n}")
    # The template ends each setting with a comma; another style needs a person.
    if not brace or rest.strip() or not body.endswith(",") or '"ignoreFiles"' in old:
        print(f'knip_opencode: add "{PLUGINS.as_posix()}/*.js" to ignoreFiles of {CONFIG}', file=sys.stderr)
        return
    CONFIG.write_bytes(f"{body}\n{LINES.rstrip()}{brace}{rest}".encode())


if __name__ == "__main__":
    main()
