# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Audit the §D.4 implications given checked routes, without rebuilding the lists."""

import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import check


def prepare(work):
    for name in ("Thresholds.lean", "Endpoints.lean"):
        (work / name).write_bytes(Path(__file__).with_name(name).read_bytes())


if __name__ == "__main__":
    check.supplement(
        __doc__, prepare, "Endpoints", re.compile(r"Thresholds|" + check.MODULE.pattern)
    )
