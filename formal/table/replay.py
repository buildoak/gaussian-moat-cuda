"""Check the second-base table read from both reference implementations via Lean."""
from pathlib import Path
import re
import sys

import words

FORMAL = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(FORMAL))
import check

MODULES = re.compile(rf"(?:{check.MODULE.pattern}|Table|WordBits|WordZero|WordData)")


if __name__ == "__main__":
    check.supplement(__doc__, lambda work: words.emit(work, FORMAL), "Table", MODULES)
