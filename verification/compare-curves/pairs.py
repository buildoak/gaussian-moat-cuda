#!/usr/bin/env python3
# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Check every recorded exception to the one-sided base-2 screen."""

import json
import re
import sys
from collections import Counter
from pathlib import Path

from check import require

ROOT = Path(__file__).resolve().parent


def norm(point):
    x, b = point
    return x * x + b * b


def passes(point):
    x, b = point
    require(x >= b > 0, "expected an off-axis point in the octant")
    n = norm(point)
    require(113 < n < 2**62, "exception norm range")
    for p in (2, 3, 5, 13, 17, 29, 37, 41, 53, 61, 73, 89, 97, 101, 109, 113):
        if n % p == 0:
            return False
    d = n - 1
    while d % 2 == 0:
        d //= 2
    if pow(2, d, n) == 1:
        return True
    while d < n - 1:
        if pow(2, d, n) == n - 1:
            return True
        d *= 2
    return False


def validate(row):
    p, q = row["inside"], row["outside"]
    require(0 < sum((a - b) ** 2 for a, b in zip(p, q)) <= row["K"], "jump")
    require(passes(p) and passes(q), "failed the preliminary screen")
    require(row["reject"] in ("inside", "outside"), "rejection endpoint")
    n, d = row["norm"], row["divisor"]
    require(n == norm(row[row["reject"]]) and 1 < d < n and n % d == 0, "factor")
    return (row["K"], *p, *q)


def trace(path):
    k = None
    for line in path.read_text().splitlines():
        head = re.match(r"K=(\d+) checked moves=", line)
        if head:
            k = int(head[1])
        if line.startswith("retained pair "):
            m = re.fullmatch(r"retained pair (\d+),(\d+) to (\d+),(\d+)", line)
            require(k and m, "malformed pair trace")
            yield (k, *map(int, m.groups()))


def main(logs):
    data = json.loads((ROOT / "pairs.json").read_bytes())
    rows = json.loads((ROOT / "receipt.json").read_bytes())
    records = [validate(row) for row in data]
    require(len(set(records)) == len(records), "duplicate pair")
    require(
        Counter(r[0] for r in records)
        == Counter({row["K"]: row["retained_pairs"] for row in rows}),
        "record counts",
    )
    if logs:
        require(
            sorted(records) == sorted(r for path in logs for r in trace(path)),
            "disagreement with fresh full-run trace",
        )
    print(f"{len(records)} candidate jumps, each blocked by a proper divisor.")


if __name__ == "__main__":
    main([Path(name) for name in sys.argv[1:]])
