"""Propose arithmetic for the three short searches, from the saved captures.

Run check.py to verify the result without using the captures.
"""
from __future__ import annotations
from pathlib import Path
import argparse
import json
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[2] / "formal/farm"))
import sites
import table


def norm(p):
    return (20_000_000 + p[0])**2 + (70_206_976 + p[1])**2


def inputs():
    primes = set()
    for spec in (table.T, table.U):
        tile = table.read(spec)
        for i in range(len(tile["prime_pos"])):
            a, b = table.point(tile, i)
            primes.add((a - 20_000_000, b - 70_206_976))
    active = set()
    for p, radius in [((-1, 38), 9), ((1, 54), 3), ((3, 74), 9)]:
        visits = {p}
        for _ in range(radius):
            active.update(visits)
            visits |= {q for q in primes if any((x-q[0])**2+(y-q[1])**2 <= 36 for x, y in visits)}
    tests = {(x+i, y+j) for x, y in active for i in range(-6, 7)
             for j in range(-6, 7) if i*i + j*j <= 36}
    nodes = sorted(tests & primes)
    certs = sites.lucas([norm(q) for q in nodes])
    small = sites.divisors(2*max(norm(p) for p in tests))
    data = []
    for u in sorted(tests - primes):
        n = norm(u)
        d = next(p for p in small if n % p == 0)
        data.append([*u, d])
    return {"primes":nodes,"omitted":data,
            "lucas":[[n,a,fs] for n,(a,fs) in sorted(certs.items())]}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--save", type=Path, help="also write a new file")
    opts = parser.parse_args()
    result = inputs()
    text = json.dumps(result, separators=(",", ":")) + "\n"
    if opts.save:
        with opts.save.open("x") as f:
            f.write(text)
    else:
        table.require(text == (HERE / "data.json").read_text(), "the small certificate differs")
    print(len(result["primes"]), "primes,", len(result["omitted"]), "exclusions and",
          len(result["lucas"]), "primality certificates.")
