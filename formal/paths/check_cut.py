"""Check the jump across the cut in §2.3 and its entire six-prime component."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import check


def prepare(work):
    source = Path(__file__).with_name("Cut.lean")
    (work / source.name).write_bytes(source.read_bytes())


if __name__ == "__main__":
    check.supplement(__doc__, prepare, "Cut", check.MODULE)
