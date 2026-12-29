"""Point the files of a project at base.*, the new names of kit.*.

An update never changes these files. With an old path, lefthook runs no hooks
and still passes.
"""

import re
import subprocess
import sys
from pathlib import Path

# The files that the template creates, in the root and in a project of a
# monorepo. The rest is only named in the warning.
OWNED = re.compile(
    r"(^|/)(\.betterleaks\.toml|\.gitlab-ci\.yml|\.lefthook\.yml|\.mise\.toml|\.oxlintrc\.jsonc"
    r"|\.ruff\.toml|\.stylelintrc\.yml|docker-bake\.hcl|tsconfig[^/]*\.json)$"
)
SUFFIX = rb"\.(?:toml|ya?ml|hcl|jsonc?|json5)\b"
PATHS = re.compile(
    rb"(\.config/(?:bake|betterleaks|gitlab|lefthook|mise/conf\.d|oxlint|renovate|ruff|stylelint|typescript)/"
    rb"|\bconf\.d/)kit(?=" + SUFFIX + rb")"
)
VARIABLE = re.compile(rb"\bkit_release_age\b")
OLD = re.compile(rb"\bkit\\*" + SUFFIX + rb"|\bkit_release_age\b")


def tracked() -> list[Path]:
    """Return the files of git, without links and deleted files."""
    out = subprocess.run(["git", "ls-files", "-z"], check=True, capture_output=True)
    paths = [Path(name) for name in out.stdout.decode().split("\0") if name]
    return [path for path in paths if path.is_file() and not path.is_symlink()]


def main() -> None:
    left = []
    for path in tracked():
        old = path.read_bytes()
        new = old
        if OWNED.search(path.as_posix()):
            new = VARIABLE.sub(b"base_release_age", PATHS.sub(rb"\1base", old))
            if new != old:
                path.write_bytes(new)
        if OLD.search(new):
            left.append(path.as_posix())
    if left:
        print(
            "neutral_base_names: the configs kit.* are now base.*."
            f" Check the old names in: {', '.join(left)}",
            file=sys.stderr,
        )


if __name__ == "__main__":
    main()
