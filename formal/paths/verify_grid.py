# /// script
# requires-python = ">=3.9"
# dependencies = []
# ///
"""Prove the exact number of active tiles at width 15,788.

No GPU output enters this proof. Counting the jobs does not say which
TileOp each job emitted or whether the scan was negative.
"""

import argparse
from hashlib import sha256
from math import isqrt
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

from verify import FORMAL, balanced, check_axioms, require, run_lean

INNER, OUTER, SIDE = 80_000_000, 80_015_788, 256
COLUMNS = 1 + isqrt(OUTER**2 // 2) // SIDE
BLOCK = 128
GROUP = 32 * BLOCK


def rows(i):
    """Propose the extremal active row numbers, using only integer squares."""
    x = i * SIDE
    # The top edge must reach the diagonal and the inner circle. The first
    # row to reach a positive integer ordinate b is (b-1)//SIDE, since
    # adjacent rows both include the common edge.
    low = max(
        i - 1,
        isqrt((INNER**2 - 1) // 2) // SIDE,
        isqrt(max(0, INNER**2 - 1 - (x + SIDE) ** 2)) // SIDE,
    )
    high = isqrt(OUTER**2 - x**2) // SIDE
    return low, high


def encode(start, stop):
    """Three bits per column. The first entry records no change."""
    lower, upper = rows(start)
    code, count = 0, 0
    for i in range(start, stop):
        lo, hi = rows(i)
        require(-1 <= lo - lower <= 1 and 0 <= upper - hi <= 1, "unexpected change of row")
        digit = (lo - lower + 1) + 4 * (upper - hi)
        code |= digit << (3 * (i - start))
        lower, upper = lo, hi
        count += hi - lo + 1
    return code, count


def proof():
    out = [
        "import TileOp.WalkGrid",
        "import TileOp.WalkThreshold",
        "",
        "namespace TileOp.PaperRoute",
        "open Walk Walk.GridAudit",
        "set_option Elab.async false",
        "set_option maxRecDepth 8192",
        "set_option maxHeartbeats 2000000",
        "",
    ]

    def join(names):
        return balanced(names, lambda left, right: f"(Tally.append {left} {right})")

    def statement(name, start, stop, count):
        out.append(
            f"private theorem {name} : Tally {INNER} {OUTER} {SIDE} {start} {stop - start} {count} :="
        )

    total = 0
    groups = []
    for start in range(0, COLUMNS, GROUP):
        stop = min(start + GROUP, COLUMNS)
        group_total, blocks = 0, []
        for i in range(start, stop, BLOCK):
            last = min(i + BLOCK, stop)
            code, count = encode(i, last)
            lo, hi = rows(i)
            blocks.append(f"part{i}")
            statement(blocks[-1], i, last, count)
            out.append(f"  tally (by decide) (by decide) {lo} {hi} 0x{code:x} (by decide +kernel)")
            group_total += count
        groups.append(f"batch{start}")
        statement(groups[-1], start, stop, group_total)
        out += ["  " + join(blocks), ""]
        total += group_total
    statement("complete", 0, COLUMNS, total)
    out += [
        "  " + join(groups),
        "",
        f"theorem tower_count : Grid.jobCount {INNER} {OUTER} {SIDE} = {total} :=",
        "  complete.jobs (shell_columns (w := 15788) (by decide) (by decide))",
        "#check tower_count",
        "#print axioms tower_count",
        "end TileOp.PaperRoute",
        "",
    ]
    return "\n".join(out)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--save", type=Path, help="keep the Lean source in a new directory")
    args = parser.parse_args()
    for module in ["TileOp.WalkGrid", "TileOp.WalkThreshold"]:
        subprocess.run(["lake", "build", module], cwd=FORMAL, check=True)
    data = proof().encode("utf-8")
    name = "TileCount.lean"
    if args.save:
        args.save.mkdir(parents=True)
        (args.save / name).write_bytes(data)
    print(f"Checking {COLUMNS:,} columns with the Lean kernel.", flush=True)
    with TemporaryDirectory(prefix="moat-count-") as tmp:
        work = Path(tmp).resolve()
        (work / name).write_bytes(data)
        log = run_lean(work, "TileCount")
        check_axioms(log, ("tower_count",))
    print("Generated Lean source SHA-256", sha256(data).hexdigest())


if __name__ == "__main__":
    main()
