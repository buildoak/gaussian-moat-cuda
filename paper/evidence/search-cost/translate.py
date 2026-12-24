"""Recover the 129 answers in §D.4. The 16 exclusions use one recorded CPU bound."""

from __future__ import annotations

import argparse
import csv
import importlib.util
import json
from hashlib import sha256
from pathlib import Path

HERE = Path(__file__).resolve().parent
DIRECT = HERE.parents[2] / "verification/direct-annulus"
spec = importlib.util.spec_from_file_location("thresholds", DIRECT / "thresholds/check.py")
if spec is None or spec.loader is None:
    raise ImportError("missing walk checker in verification/direct-annulus/thresholds")
thresholds = importlib.util.module_from_spec(spec)
spec.loader.exec_module(thresholds)
require = thresholds.require

A, B = 72_739_432, 72_739_560
W, D = 32_768, 6
T = 72_772_312
END = (2_533_144, 72_728_205)
M = 5_295_808_621_046_761
WALK = "84d9ccfab98ca9a0f4d2a8bdbe9fed9fc73f0bb7265da0390addd71e0e08bea4"
SCAN = "d043886a8db6f4451319adc042e9a08c3f65084748022e57138c190acd9c605b"


def record(path, digest):
    raw = path.read_bytes()
    require(sha256(raw).hexdigest() == digest, f"digest of {path.name}")
    return json.loads(raw, object_pairs_hook=thresholds.unique)


def may_positions():
    """Use the actual two logs. No verdict is inferred between two samples."""
    with (HERE / "runs.csv").open(newline="") as f:
        rows = [
            row
            for row in csv.DictReader(f)
            if row["width"] == str(W) and A <= int(row["r_inner"]) <= B
        ]
    sampled = {}
    for row in rows:
        r = int(row["r_inner"])
        require(row["date"] == "2026-05-08" and int(row["r_outer"]) == r + W, "May annulus")
        require(r not in sampled, "duplicate May scan")
        sampled[r] = (int(row["row"]), row["verdict"])
    require(
        sampled == {A: (30, "SPANNING"), B: (31, "MOAT"), B - 64: (32, "SPANNING")},
        "historical rows",
    )
    return sampled


def trim(norms, r):
    """Return inclusive zero-based indices in the long walk, in its original order."""
    end = next(i for i, n in enumerate(norms) if n >= (r + W - D) ** 2)
    # Looking back is important. The walk can go inside the new inner circle
    # many times before reaching the outer collar.
    start = end
    while start > 0 and norms[start - 1] >= r**2:
        start -= 1
    require(r**2 <= norms[start] <= (r + D) ** 2, "first landing")
    require((r + W - D) ** 2 <= norms[end] <= (r + W) ** 2, "last landing")
    require(
        start < end and all(r**2 <= n <= (r + W) ** 2 for n in norms[start : end + 1]),
        "retained annulus",
    )
    return start, end


def exclude(scan, r):
    """Check containment of the barrier and the inequality needed from the scan."""
    require(
        scan["scope"] == "FULL" and scan["result"] == "NO_CROSSING_IN_SUPERGRAPH", "scope of sweep"
    )
    require((scan["k_sq"], scan["inner"], scan["outer"]) == (D**2, B, B + W), "geometry of sweep")
    require(
        scan["max_inner_connected_norm_sq"] == M == END[0] ** 2 + END[1] ** 2,
        "upper bound in sweep",
    )
    require(scan["farthest"] == list(END), "reported farthest point")
    require(M < (T + 1 - D) ** 2, "collar not excluded")
    require(
        0 < r <= B and B + D < T + 1 <= min(r + W, scan["outer"]),
        "annulus does not contain the barrier",
    )


def recover(doc, scan):
    walk = thresholds.check_walk(doc, D**2, A, T, 36_954, END)
    require(walk["maximum"] == M, "different endpoint")
    norms = [p["a"] ** 2 + p["b"] ** 2 for p in doc["path"]]
    sampled = may_positions()
    answers = []
    for r in range(A, B + 1):
        if r + W <= T:
            i, j = trim(norms, r)
            answer = "SPANNING"
        else:
            exclude(scan, r)
            i = j = ""
            answer = "MOAT"
        if r in sampled:
            require(answer == sampled[r][1], "recovered answer differs from log")
        answers.append((r, r + W, sampled[r][0] if r in sampled else "", answer, i, j))
    gap = [x for x in answers if B - 64 < x[0] < B and x[2] == ""]
    require(len(gap) == 63 and sum(x[3] == "SPANNING" for x in gap) == 48, "untested interval")
    require(len(answers) == 129 and sum(x[3] == "SPANNING" for x in answers) == 113, "count")
    return walk, answers


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--native", type=Path, help="also run span_cert_check and a negative control"
    )
    parser.add_argument(
        "--tsv", type=Path, help="write positions and inclusive walk indices to a new file"
    )
    args = parser.parse_args()
    doc = record(HERE / "translate.json", WALK)
    scan = record(DIRECT / "evidence/lower.json", SCAN)
    walk, answers = recover(doc, scan)
    if args.native:
        thresholds.native_check(args.native.resolve(), doc)
    if args.tsv:
        with args.tsv.open("x", newline="") as f:
            out = csv.writer(f, delimiter="\t", lineterminator="\n")
            out.writerow(("inner", "outer", "May_8_row", "conclusion", "first_index", "last_index"))
            out.writerows(answers)
    print(f"PASS {walk['jumps']:,} jumps, {walk['inward']:,} inwards. Recovered 113 subwalks.")
    print(
        f"The CPU bound excludes 16 annuli. Its margin in squared radius is {(T + 1 - D) ** 2 - M:,}."
    )
    print("Of 63 untested positions between rows 32 and 31, 48 give crossings and 15 exclusions.")
    print("The CPU sweep is an input. No assumption on monotonicity under translation.")


if __name__ == "__main__":
    main()
