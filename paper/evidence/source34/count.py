"""Compare the one-device census with the two-device join in §§6.3 and D.7.

Check the arithmetic and commitments, leaving the large computations
as inputs. replay.py performs the independent sample and grid checks.
"""
from __future__ import annotations
import csv
from decimal import Decimal
import gzip
from hashlib import sha256
from io import StringIO
import json
from math import isqrt
from pathlib import Path

HERE = Path(__file__).resolve().parent
FOLDER = HERE / "measurements"
VERIFICATION = HERE.parents[2] / "verification"


def check(ok, what):
    if not ok:
        raise ValueError(what)


def main():
    sums = (FOLDER/"SHA256SUMS").read_text().splitlines()
    files = {p.name for p in FOLDER.iterdir()} - {"SHA256SUMS"}
    for line in sums:
        h, name = line.split("  ")
        check(name in files, "repeated or missing entry")
        files.remove(name)
        check(h == sha256((FOLDER/name).read_bytes()).hexdigest(), name)
    check(not files, "unlisted entry")

    runs = list(csv.DictReader(StringIO((FOLDER/"runs.csv").read_text())))
    records = json.loads((FOLDER/"records.json").read_bytes(), parse_float=Decimal)
    controls = [(478, 10179, 0), (768, 24220, 0), (2048, 148096, 1),
                (8192, 1979012, 219), (11319, 3639120, 605)]
    expected = [(r, mode, n, n-missed) for r, n, missed in controls
                for mode in ("serial", "overlap")]
    observed = [(int(t["outer"]), t["mode"], int(t["in_disk"]), int(t["reachable"]))
                for t in runs if t["case"] != "run1"]
    check(sorted(observed) == sorted(expected), "five pairs of control counts")
    run, = [t for t in runs if t["case"] == "run1"]
    row, = [t for t in records["rows"] if t["id"] == "run1"]
    key = row["original_sha256"]["source34.json"]
    raw = gzip.decompress((FOLDER/(key+".census.gz")).read_bytes())
    check(sha256(raw).hexdigest() == key, "projected census")
    census = json.loads(raw)
    check(census["status"] == run["status"] == "DIAGNOSTIC_NON_CLAIM", "sample only")
    s = census["summary"]
    check(census["prefix"] == dict(collar=60, reached=694, strict_inner=634), "small disk")
    check(len(census["samples"]) == int(run["samples"]) == 512, "sample size")
    check(s["source_components"] == 1 and s["meets_outer"] is False, "crossing")
    check(s["tiles"] == int(run["tiles"]) == 3535361206, "tiles")
    total, count = 634+s["shell_primes"], 634+s["source_primes"]
    check(count == int(run["reachable"]) == row["disk_count"] == 6712781530440, "count")
    check(total == int(run["in_disk"]) == 8944826920731, "population")
    x, y = s["a"], s["b"]
    square = x*x+y*y
    summary = json.loads((HERE.parent/"supplement/sweeps/tip34.json").read_bytes())["record"]
    walk = json.loads((VERIFICATION/"origin-walk/k34.json").read_bytes())
    joined = json.loads((HERE.parent/"connectivity/split34/joined.json").read_bytes())
    check(joined["summary"] == s, "single and split census summaries")
    check(joined["grid_and_witnesses"] == row["measurement"]["hashes"], "grid and witnesses")
    check(summary["k_sq"] == census["k_sq"] == walk["k"] == 34, "K")
    check(summary["outer"] == census["r_outer"] == joined["outer"] == 24289458, "radius")
    check(summary["inner"] == 24027314 and summary["scope"] == "FULL"
          and summary["result"] == "NO_CROSSING_IN_SUPERGRAPH", "upper sweep")
    check([x,y] == walk["end"] == summary["farthest"], "other computations")
    check(square == s["max_norm_sq"] == summary["max_inner_connected_norm_sq"]
          == 589977476476321, "upper bound")
    table = (HERE/"disk34.tsv").read_bytes()
    check(sha256(table).hexdigest() == "5668baf04c7945d31884e70df88c602b5ec0c22e27c7ce1a3e169aa77f5a921d",
          "archived disk counts")
    disks = {}
    for line in table.splitlines():
        r, split, _, axis, n = map(int, line.split())
        check(1 + split + axis == n, "octant arithmetic")
        disks[r] = n
    check(len(disks) == 3 and disks[24289458**2] == total, "other count")
    check(disks[square + 34 + isqrt(136*square)] == 8944826770470, "one jump farther")
    check(total - count == 2232045390291, "unreachable in the disk")
    check(disks[square] - count == 2232041075738, "unreachable through the maximum")

    t = row["measurement"]["cuda_stage_timings_seconds"]
    clock = row["measurement"]["timings_seconds"]["total"]
    pair = t["k1_sieve"] + t["mr"]
    check(round(clock, 3) == Decimal("32833.432"), "engine clock")
    check(round(100*pair/clock, 3) == Decimal("50.868"), "clock ratio")
    print("Five pairs of control counts agree.")
    print(f"Both censuses, the walk and the upper sweep agree at ({x}, {y}).")
    print(f"Both censuses report {count:,} reachable primes out of {total:,}.")
    print(f"This leaves {total-count:,} outside the reported component.")
    print(f"Of the latter, {disks[square]-count:,} at or below the proposed maximum.")
    print(f"Sieve {t['k1_sieve']:.3f} s, primality {t['mr']:.3f} s, elapsed {clock:.3f} s.")
    print(f"Device intervals / elapsed {100*pair/clock:.3f}%. Intervals can overlap other work.")
    print("This compares records. It does not verify the global count.")


if __name__ == "__main__":
    main()
