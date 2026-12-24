"""Check the two neighbouring reports for T and U, including all 512 bytes.

Run with Lean 4.22.0 on PATH. Only the Python standard library and the
checked-in public captures are used. No CUDA, mathlib or Lake cache.
"""
from __future__ import annotations

import json
from pathlib import Path
import re
import shutil
import sys

import roots
import sites
import table

HERE = Path(__file__).resolve().parent
FORMAL = HERE.parent
sys.path.insert(0, str(FORMAL))
import check

SUPPLEMENTS = ("FarmCorner", "Bridge", "Farm")
MODULES = re.compile(rf"(?:{check.MODULE.pattern}|(?:Farm|East)(?:Table|Packet|Decode|"
                     rf"Ports|Roots|Sites|Letter)|{'|'.join(SUPPLEMENTS)})")


def generate(work):
    for s in (table.T, table.U):
        t = table.read(s)
        table.emit(work, s, t)
        table.write(work, s, "Ports")
        roots.emit(work, s, t)
        sites.emit(work, s, t)
        # Read the literal back from the file that goes to Lean. Any
        # discrepancy here is a provenance failure, even if Lean succeeds.
        text = (work / f"{s.module}Table.lean").read_text()
        literal = text.split("def wire : List Nat :=\n", 1)[1].split("\n\n", 1)[0]
        table.require(json.loads(literal) == t["dispatch_report"], "wrong recorded bytes")
    for stem in SUPPLEMENTS:
        name = stem + ".lean"
        shutil.copyfile(HERE / name, work / name)


if __name__ == "__main__":
    check.supplement(__doc__, generate, "Farm", MODULES)
