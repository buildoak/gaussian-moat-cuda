# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Audit the fixed-width implications in §6.2 without rebuilding the walk."""

import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import check


def prepare(work):
    for name in ("Thresholds.lean", "Translate.lean"):
        (work / name).write_bytes(Path(__file__).with_name(name).read_bytes())


if __name__ == "__main__":
    check.supplement(
        __doc__, prepare, "Translate", re.compile(r"Thresholds|" + check.MODULE.pattern)
    )
