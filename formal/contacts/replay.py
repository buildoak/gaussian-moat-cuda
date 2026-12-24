# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Check the contact argument and the finite network of §7.6."""

import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import check


def prepare(work):
    for name in ("Contacts.lean", "Network.lean", "Boundary.lean"):
        (work / name).write_bytes(Path(__file__).with_name(name).read_bytes())


if __name__ == "__main__":
    imports = re.compile(r"Contacts|Network|" + check.MODULE.pattern)
    check.supplement(__doc__, prepare, "Boundary", imports)
