"""Check the three conditional cutoffs and origin bounds in §D.4 without rebuilding walks."""
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import check


def prepare(work):
    source = Path(__file__).with_name("Thresholds.lean")
    (work / source.name).write_bytes(source.read_bytes())


if __name__ == "__main__":
    check.supplement(__doc__, prepare, "Thresholds", check.MODULE)
