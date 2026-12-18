"""Read Appendix D.6 from three records. No CUDA or C++ required.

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
    summary = json.loads((VERIFICATION/"direct-annulus/evidence/tip34.json").read_bytes())["record"]
    walk = json.loads((VERIFICATION/"origin-walk/k34.json").read_bytes())
    check(summary["k_sq"] == census["k_sq"] == walk["k"] == 34, "K")
    check(summary["outer"] == census["r_outer"] == 24289458, "radius")
    check([x,y] == walk["end"] == summary["farthest"], "other computations")
    check(square == s["max_norm_sq"] == summary["max_inner_connected_norm_sq"]
          == 589977476476321, "upper bound")
    table = (HERE.parent/"k32-coverage/counts/disk34.tsv").read_text()
    disks = {}
    for line in table.splitlines():
        r, split, _, axis, n = map(int, line.split())
        check(1 + split + axis == n, "octant arithmetic")
        disks[r] = n
    check(len(disks) == 3 and disks[24289458**2] == total, "other count")
    check(total - count == 2232045390291, "unreachable in the disk")
    check(disks[square] - count == 2232041075738, "unreachable through the maximum")

    t = row["measurement"]["cuda_stage_timings_seconds"]
    clock = row["measurement"]["timings_seconds"]["total"]
    pair = t["k1_sieve"] + t["mr"]
    check(round(clock, 3) == Decimal("32833.432"), "engine clock")
    check(round(100*pair/clock, 3) == Decimal("50.868"), "clock ratio")
    print(f"At ({x}, {y}) the three recorded endpoints agree.")
    print(f"Of {total:,} primes, {count:,} reported reachable and {total-count:,} out of reach.")
    print(f"Of the latter, {disks[square]-count:,} at or below the proposed maximum.")
    print(f"Sieve {t['k1_sieve']:.3f} s, primality {t['mr']:.3f} s, elapsed {clock:.3f} s.")
    print(f"Device intervals / elapsed {100*pair/clock:.3f}%. Intervals can overlap other work.")
    print("This compares records. It does not verify the global count.")


if __name__ == "__main__":
    main()
