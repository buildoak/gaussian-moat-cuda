"""Propose Lucas certificates for the entries of each table and a divisor for every gap.

Run replay.py to generate and check the arithmetic in the Lean kernel.
"""
from __future__ import annotations

from pathlib import Path
import sys

import table

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from paths.verify import divisors, literal, lucas

SIDE = 269
BITS = 27


def norm(x, y):
    return x*x + y*y


def witnesses(t, spec):
    """One integer per row, from left to right starting at the low bits."""
    indices = {k: i for i, k in enumerate(t["prime_pos"])}
    table.require(len(indices) == spec.sites, "repeated or missing position")
    x0, y0 = (a - 6 for a in t["origin"])
    largest = norm(x0 + SIDE - 1, y0 + SIDE - 1)
    # divisors(m) covers trial division through sqrt(m/2).
    primes = divisors(2 * largest)
    for row in range(SIDE):
        word = 0
        for col in range(SIDE):
            k = row * SIDE + col
            if k in indices:
                w = indices[k]
            else:
                n = norm(x0 + col, y0 + row)
                d = next((p for p in primes if n % p == 0), None)
                table.require(d is not None, f"no divisor for position {k}")
                w = spec.sites + d
            table.require(0 <= w < 2**BITS, "witness too large")
            word |= w << (BITS * col)
        yield hex(word)


def proofs(values):
    """Each factor points to a smaller prime whose proof is already in scope."""
    certs = lucas(values)
    for p, (a, fs) in sorted(certs.items()):
        factors = ", ".join(f"p{q}" for q in fs)
        yield (f"private def p{p} := TwoFarm.certifyBlock {p} {a} "
               f"[{factors}] (by decide +kernel)")


def batches(items, predicate, step, stride, size, columns):
    """Check bounded groups so failures point to a specific interval."""
    for start in range(0, len(items), size):
        group = items[start:start+size]
        stop = (start + len(group)) * stride
        yield (f"private theorem {predicate.lower()}{stop} : {predicate} {stop} :=\n"
               f"  {step} {predicate.lower()}{start * stride}\n"
               f"    {literal(group, columns)}\n"
               "    (by decide +kernel)")


def emit(directory, spec, t):
    values = [norm(*table.point(t, i)) for i in range(spec.sites)]
    primes = "\n".join(proofs(values))
    listed = batches([f"p{p}" for p in values], "Listed", "extend", 1, 32, 4)
    covered = batches(list(witnesses(t, spec)), "Covered", "cover", SIDE, 4, 1)
    return table.write(directory, spec, "Sites", PRIMES=primes,
                       LISTED="\n\n".join(listed), COVERED="\n\n".join(covered))
