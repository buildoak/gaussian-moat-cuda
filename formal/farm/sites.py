"""Propose Lucas certificates for the entries of each table and a divisor for every gap.

Run replay.py to generate and check the arithmetic in the Lean kernel.
"""
from __future__ import annotations

from array import array
from math import isqrt

import table

SIDE = 269
BITS = 27


def divisors(maximum):
    """Small ordinary primes for trial division of the predecessors."""
    # For an odd prime candidate n, (n - 1)/2 bounds its odd part.
    # Work in blocks so only the primes themselves stay in memory.
    limit = isqrt(maximum // 2) + 2
    top = isqrt(limit - 1) + 1
    sieve = bytearray(b"\x01") * top
    for p in range(2, isqrt(top - 1) + 1):
        if sieve[p]:
            sieve[p * p :: p] = bytes((top - 1) // p - p + 1)
    base = [p for p in range(2, top) if sieve[p]]
    result = array("I")
    block = 1 << 22
    for start in range(2, limit, block):
        end = min(start + block, limit)
        mask = bytearray(b"\x01") * (end - start)
        for p in base:
            if p * p >= end:
                break
            low = max(p * p, start + (-start) % p)
            if low < end:
                mask[low - start :: p] = bytes((end - 1 - low) // p + 1)
        result.extend(i for i, flag in enumerate(mask, start) if flag)
    return result


def prime_hint(x):
    """A Miller-Rabin filter for proposing factors. The proof uses Lucas."""
    if x <= 2 or x % 2 == 0:
        return x == 2
    d = x - 1
    s = 0
    while d % 2 == 0:
        d //= 2
        s += 1
    for a in (2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37):
        if a >= x:
            break
        z = pow(a, d, x)
        if z == 1 or z == x - 1:
            continue
        for _ in range(s - 1):
            z = z * z % x
            if z == x - 1:
                break
        else:
            return False
    return True


def factors(n, primes):
    """Propose a complete factorization of n-1, including repeated factors."""
    x = n - 1
    for q in primes:
        if q * q > x:
            break
        if x % q:
            continue
        while x % q == 0:
            yield q
            x //= q
        # A cheap hint that we can stop trial division. Every factor must
        # still have a complete recursive primality proof, including x.
        if x > 1 and prime_hint(x):
            break
    if x > 1:
        yield x


def lucas(values):
    """Certificates shared by all pieces. Failure to generate proves nothing."""
    table.require(all(2 <= n < 2**64 and (n == 2 or n % 2) for n in values), "invalid prime candidate")
    primes = divisors(max(values))
    certs = {}

    def visit(n):
        if n in certs:
            return
        fs = list(factors(n, primes))
        distinct = sorted(set(fs))
        for q in distinct:
            visit(q)
        for a in range(1, min(n, 4096)):
            if pow(a, n - 1, n) == 1 and all(pow(a, (n - 1) // q, n) != 1 for q in distinct):
                certs[n] = (a, fs)
                return
        raise ValueError(f"no Lucas certificate found for {n}")

    for n in values:
        visit(n)
    return certs


def literal(items, columns=2):
    """Keep long coordinate and prime lists readable in the generated source."""
    rows = [", ".join(items[i : i + columns]) for i in range(0, len(items), columns)]
    return "[" + ",\n     ".join(rows) + "]"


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
