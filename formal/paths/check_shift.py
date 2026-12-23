"""Check the two 15–16 May boundary tests and the five possible landings in §C.4."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import check


def prepare(work):
    source = Path(__file__).with_name("Shift.lean")
    (work / source.name).write_bytes(source.read_bytes())


if __name__ == "__main__":
    check.supplement(__doc__, prepare, "Shift", check.MODULE)
