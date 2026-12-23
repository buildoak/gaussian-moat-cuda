"""Replay the three changes of answer in §D.4 using integer arithmetic.

The positive checks use only prime coordinates. The negative checks
compare a threshold with a previously computed upper bound. They do
not establish that bound.
"""

from __future__ import annotations

import argparse
import json
import subprocess
from hashlib import sha256
from math import isqrt
from pathlib import Path
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
CALIBRATION = HERE.parents[2] / "paper/evidence/witnesses/k36-r80000000-w15782.json"
# Original JSON, digest, K, inner radius, positive radius, jump count, last site
CASES = {
    "high": (
        CALIBRATION,
        "50baed6d8e78f25c5a905c656aa772af4b1d081e4ce38d36e5ec7b369446a4a2",
        36,
        80000000,
        80015787,
        10332,
        (6707370, 79734161),
    ),
    "lower": (
        HERE / "lower.json",
        "7a63b3a9db2685bcda9d0ecc7cd97f54f7eb1199ded83f32828808686af22b24",
        36,
        72739560,
        72772312,
        36305,
        (2533144, 72728205),
    ),
    "k40": (
        HERE / "k40.json",
        "a6b066b268aadcc5b8bb3aee6dae5b55402d06c7fcce51ef41ad48c320e3d84b",
        40,
        855000001,
        855208013,
        307611,
        (98423873, 849525442),
    ),
}


def require(ok, message):
    if not ok:
        raise ValueError(message)


def unique(items):
    obj = dict(items)
    require(len(obj) == len(items), "duplicate key")
    return obj


def load(case):
    filename, digest, _, _, t, _, end = CASES[case]
    raw = filename.read_bytes()
    require(sha256(raw).hexdigest() == digest, "walk digest")
    record = json.loads(raw, object_pairs_hook=unique)
    if case == "high":
        require(
            record["r_outer"] == 80015782 and record["path"][-1] == {"a": 6707371, "b": 79734156},
            "calibration endpoint",
        )
        record.pop("source")
        record["path"].append({"a": end[0], "b": end[1]})
        record["r_outer"] = t
    return record


def prime(n):
    """Sorenson and Webster, Theorem 1.1. See the references in the paper."""
    require(2 <= n < 2**60, "primality input out of bounds")
    bases = (2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37)
    if n <= 37:
        return n in bases
    if not n & 1:
        return False
    s, d = 0, n - 1
    while not d & 1:
        s += 1
        d //= 2
    for a in bases:
        x = pow(a, d, n)
        if x == 1 or x == n - 1:
            continue
        for _ in range(s - 1):
            x = x * x % n
            if x == n - 1:
                break
        else:
            return False
    return True


def outer(k, t):
    """The least integer norm that meets the outer collar."""
    return t * t + k - isqrt(4 * k * t * t)


def positive(case, doc):
    """Check every jump, without reading any record of a search."""
    _, _, k, r, t, count, end = CASES[case]
    return check_walk(doc, k, r, t, count, end)


def check_walk(doc, k, r, t, count, end):
    """Verify a simple walk to its largest norm, using integer comparisons."""
    meta = {"schema_version": 1, "k_sq": k, "r_inner": r, "r_outer": t, "region": "full-octant"}
    require(type(doc) is dict and doc.keys() == meta.keys() | {"path"}, "walk fields")
    require(all(type(doc[h]) is type(v) and doc[h] == v for h, v in meta.items()), "walk geometry")
    path = doc["path"]
    require(type(path) is list and len(path) == count + 1, "length")
    lo = r * r
    hi = t * t
    u = lo + k + isqrt(4 * k * lo)
    threshold = outer(k, t)
    seen = set()
    inward = maximum = 0
    prev = None
    for i, p in enumerate(path):
        require(type(p) is dict and p.keys() == {"a", "b"}, "coordinate fields")
        x, y = p["a"], p["b"]
        require(type(x) is int and type(y) is int and 0 <= x <= y <= t, f"octant at {i}")
        n = x * x + y * y
        require(lo <= n <= hi, f"annulus at {i}")
        if prev is None:
            require(n <= u, "first site outside inner collar")
        else:
            px, py, pn = prev
            j = (x - px) ** 2 + (y - py) ** 2
            require(1 <= j <= k, f"jump at {i}")
            inward += n < pn
        require((x, y) not in seen, f"repeated point at {i}")
        seen.add((x, y))
        require(prime(n) if x else y % 4 == 3 and prime(y), f"nonprime at {i}")
        maximum = max(n, maximum)
        prev = x, y, n
    require((x, y) == end and n == maximum, "terminal maximum")
    require(n >= threshold, "last site outside outer collar")
    return {
        "k": k,
        "r": r,
        "t": t,
        "maximum": maximum,
        "endpoint": end,
        "jumps": count,
        "inward": inward,
    }


def compare(row, record):
    k, r, t, m = (row[x] for x in ("k", "r", "t", "maximum"))
    require(
        record["scope"] == "FULL" and record["result"] == "NO_CROSSING_IN_SUPERGRAPH", "scan scope"
    )
    require(
        record["k_sq"] == k and record["inner"] == r and t + 1 <= record["outer"], "scan geometry"
    )
    require(
        record["farthest"] == list(row["endpoint"]) and record["max_inner_connected_norm_sq"] == m,
        "scan maximum",
    )
    require(record["first_outer_without_candidate_crossing"] == t + 1, "first excluded radius")
    require(outer(k, t) <= m < outer(k, t + 1), "adjacent thresholds")
    require(t == isqrt(m + k + isqrt(4 * k * m)), "independent inverse calculation")
    return outer(k, t + 1) - m


def native_check(binary, doc):
    """Change just the outer radius. This path must then fail the last test."""
    with TemporaryDirectory() as name:
        f = Path(name) / "walk.json"
        for step in (0, 1):
            x = dict(doc, r_outer=doc["r_outer"] + step)
            f.write_text(json.dumps(x, separators=(",", ":")) + "\n")
            res = subprocess.run([binary, f], text=True, check=False, capture_output=True)
            if not step:
                require(
                    res.returncode == 0 and "PASS" in res.stdout + res.stderr, "native rejection"
                )
            else:
                require(
                    res.returncode == 1 and "last point is not in geo_O" in res.stderr,
                    "native control",
                )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--case", choices=CASES, help="check just one walk")
    parser.add_argument("--native", type=Path, help="also run the compiled span_cert_check")
    args = parser.parse_args()
    for name in [args.case] if args.case else CASES:
        doc = load(name)
        row = positive(name, doc)
        if args.native:
            native_check(args.native.resolve(), doc)
        print(
            f"PASS {name} at outer radius {row['t']:,}, {row['jumps']:,} jumps, {row['inward']:,} inwards",
            flush=True,
        )
        scan = HERE.parent / "evidence" / (name + ".json")
        deficit = compare(row, json.loads(scan.read_bytes(), object_pairs_hook=unique))
        print(
            f"  At {row['t'] + 1:,} the collar starts {deficit:,} above the recorded maximum.",
            flush=True,
        )
    print("The negative implications use the recorded maxima. No wide scan was run.")


if __name__ == "__main__":
    main()
