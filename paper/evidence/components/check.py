# /// script
# requires-python = ">=3.8"
# dependencies = []
# ///
"""Verify the arithmetic in rectangles.log. Regenerate the search with rectangles.cpp."""

import csv
import json
import re
from math import isqrt
from pathlib import Path

if not __debug__:
    raise RuntimeError("Run with assertions enabled.")

here = Path(__file__).resolve().parent
data = here.parents[1] / "diagrams" / "data"
R, D = 80_000_000, 6
widths = (15636, 15637, 15787, 15788, 15790)


def norm(p):
    return p[0]**2 + p[1]**2


def prime_norm(p):
    """Strong probable-prime tests in the deterministic range of Appendix D.10."""
    x, y = p
    n = norm(p)
    assert 0 < x < y and 10**12 < n < 2**54 and n % 2 == 1
    e, s = n - 1, 0
    while e % 2 == 0:
        e //= 2
        s += 1
    for a in (2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37):
        v = pow(a, e, n)
        if v == 1:
            continue
        for _ in range(s - 1):
            if v == n - 1:
                break
            v = v * v % n
        assert v == n - 1, (p, a)
    return n


def band(lo, hi, width):
    """Return the first and last integer inner radii for a given width."""
    assert width > 2 * D
    return max(1, 1 + isqrt(lo - 1) - D), isqrt(hi) + D - width


def numbers(line):
    return tuple(map(int, re.findall(r"-?\d+", line)))


# The radial intervals touch at width 12. These jumps still cross.
for r, p, q, jump in [(R, (46, 80000001), (49, 80000006), 34),
                      (72739560, (2, 72739565), (3, 72739570), 26)]:
    assert r > 2 and r % 2 == 0
    assert r**2 <= prime_norm(p) < (r+D)**2 < prime_norm(q) <= (r+2*D)**2
    assert sum((x-y)**2 for x, y in zip(p, q)) == jump <= D**2
    print(f"Width 12 at {r}: {p} to {q}, squared jump {jump}")

# Check the inputs and recorded outputs, without repeating the flood fills.
inputs = [("F", (6707370, 79734161), (6703509, 79718654), 1054494),
          ("z", (45917485, 65529274), (45900709, 65521946), 1246219)]
walk = (data / "A.xy").read_text().splitlines()
assert numbers(walk[0]) == inputs[0][2] and numbers(walk[-1]) == inputs[0][1]
assert norm(inputs[0][1]) > (R + 15636)**2
lines = iter((here / "rectangles.log").read_text().splitlines())
intervals, boxes = [], []
totals = {w: [0, 0, 0, 0] for w in widths}
for name, seed, start, expected in inputs:
    x0, x1, y0, y1, sites, primes = numbers(next(lines))
    x, y, full, a, b, c, d, *margins = numbers(next(lines))
    assert (x, y) == seed and 0 < x0 < x1 < y0 < y1
    assert expected == full <= primes <= sites == (x1-x0+1)*(y1-y0+1)
    assert margins == [a-x0, x1-b, c-y0, y1-d] and min(margins) > D
    boxes.append((x0, x1))
    i, j, lo, u, v, hi = numbers(next(lines))
    assert (u, v) == seed and prime_norm(seed) == hi
    assert prime_norm((i, j)) == lo < R**2
    assert R**2 <= prime_norm(start) <= (R+D)**2
    for x, y in (seed, start, (i, j)):
        assert a <= x <= b and c <= y <= d

    # Only fragment 0 (the one containing start) can cross in these records.
    # The C++ program would print another line for any other crossing.
    first, last = band(lo, hi, 15636)
    intervals.append((first, last))
    widest = last + 15636 - first
    print(f"{name}: {full} primes, margin {min(margins)}, r in [{first}, {last}],"
          f" {last-first+1} placements, widest band {widest}")
    for w in widths:
        width, fragment, size, starts, finishes = numbers(next(lines))
        clipped, parts, touching, eligible, crossing = numbers(next(lines))
        assert (width, fragment) == (w, 0)
        assert full >= clipped >= size + parts - 1
        assert parts >= touching >= 1 and 1 <= starts <= eligible <= clipped
        assert crossing == int(finishes > 0) == int(hi >= (R+w-D)**2)
        if w == 15636:
            counts = size, starts, finishes, parts, touching, eligible
            assert counts == {"F": (1034866, 51, 26, 38, 35, 225),
                              "z": (1131609, 152, 1, 57, 57, 547)}[name]
            print(f"  {parts} fragments, {touching} touch the inner collar."
                  f" {eligible} starts, {starts} cross, {eligible-starts} need an inward detour.")
        row = totals[w]
        row[0] += crossing
        row[1] += starts * crossing
        row[2] += finishes
        row[3] += eligible * crossing
    assert numbers(next(lines)) == (15636, first, last, first, last+15636, widest)
    assert next(lines) == "closed and connected; both extrema reached at widest placement"

assert next(lines) == "BOTH_CHECKS_COMPLETE" and next(lines, None) is None
assert boxes[0][1] + D < boxes[1][0]
assert min(b for a, b in intervals) - max(a for a, b in intervals) + 1 == 889
island = json.loads((data / "island" / "primes.json").read_text())
lo, hi = island["min_norm_sq"], island["max_norm_sq"]
assert prime_norm(island["nearest"]) == lo and prime_norm(island["farthest"]) == hi
first, last = band(lo, hi, 65536)
assert (first, last, last-first+1) == (66845907, 66894490, 48584)
print(f"889 shared placements at width 15636. Island at width 65536: {last-first+1} placements.")

with (data / "survival.tsv").open() as f:
    sweep = {int(t["width"]): t for t in csv.DictReader(f, delimiter="\t")}
assert list(sweep) == list(range(13, 15791))
assert totals[15636] == [2, 203, 27, 772] and totals[15637] == [1, 51, 24, 225]
for w, row in totals.items():
    keys = ("crossing_components", "successful_starts", "reachable_finishes")
    assert row[:3] == [int(sweep[w][k]) for k in keys]
    print(f"Width {w}: {row[1]} starts cross, {row[3]-row[1]} more need an inward detour.")
print("PASS")
