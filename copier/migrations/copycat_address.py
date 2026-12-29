"""Point a project at microconsortium/copycat, the new address of the template.

The old address works only by a redirect, which ends once a new project takes
the name kit.
"""

import re
from pathlib import Path

ANSWERS = Path(".copier-answers.yml")
ADDRESS = re.compile(rb"^(_src_path: .*[:/]microconsortium/)kit(?=(?:\.git)?/?['\"]?\r?$)", re.MULTILINE)


def main() -> None:
    if not ANSWERS.is_file():
        return
    old = ANSWERS.read_bytes()
    new = ADDRESS.sub(rb"\1copycat", old)
    if new != old:
        ANSWERS.write_bytes(new)


if __name__ == "__main__":
    main()
