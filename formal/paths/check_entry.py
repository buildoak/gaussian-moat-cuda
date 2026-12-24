"""Check §7.5 using the same nine-start example as in §1.5."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import check


def prepare(work):
    source = Path(__file__).with_name("LastEntry.lean")
    (work / source.name).write_bytes(source.read_bytes())


if __name__ == "__main__":
    check.supplement(__doc__, prepare, "LastEntry", check.MODULE)
