"""Check a proposed walk from (1,1) to either published tip. Standard library only.

The argument of this script is always a walk, never a search log.
Every decompressed byte is one more jump. No bytes may trail the walk.
"""
from __future__ import annotations

from argparse import ArgumentParser
from hashlib import sha256
from pathlib import Path
import json
import subprocess
import zlib

HERE = Path(__file__).resolve().parent
TARGETS = {
    34: ((3_587_889, 24_023_000), 589_977_476_476_321, 5),
    36: ((33_129_139, 58_086_090), 4_471_533_702_369_421, 6),
}
MAX_STEPS = 100_000_000


def require(ok, why):
    if not ok:
        raise ValueError(why)


def prime(n):
    """First twelve prime bases. See Sorenson & Webster, Theorem 1.1."""
    require(0 <= n <= TARGETS[36][1], "outside the primality range")
    if n < 3 or n % 2 == 0:
        return n == 2
    d, r = n-1, 0
    while not d % 2:
        d //= 2
        r += 1
    for p in (2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37):
        if p >= n:
            continue
        t = pow(p, d, n)
        if t == 1 or t == n-1:
            continue
        for _ in range(r-1):
            t = (t*t) % n
            if t == n-1:
                break
        else:
            return False
    return True


def track(data, end=None, *, k=34, geometry_only=False):
    tip, limit, m = TARGETS[k]
    base = 2*m+1
    if end is None:
        end = tip
    require(0 < len(data) <= MAX_STEPS, "unexpected length")
    x, y, n = 1, 1, 2
    longest = inward = streak = first = last = full = 0
    for i, code in enumerate(data, 1):
        a, b = code // base - m, code % base - m
        length = a*a+b*b
        if not 0 < length <= k:
            raise ValueError(f"bad jump {i}")
        x += a
        y += b
        before, n = n, x*x + y*y
        if not (0 <= x <= y and n <= limit):
            raise ValueError(f"jump {i} left the checked octant or disk")
        if not geometry_only and not (prime(n) if x else y % 4 == 3 and prime(y)):
            raise ValueError(f"jump {i} lands on a composite")
        if n < before:
            first = first or i
            last = i
            streak += 1
            longest = max(longest, streak)
            inward += 1
        else:
            streak = 0
        full += length == k
    require((x, y) == end, "missing endpoint")
    return dict(jumps=len(data), inward=inward, first_inward=first, last_inward=last,
                longest_run=longest, full_length=full)


def unpack(file):
    require(0 < file.stat().st_size <= MAX_STEPS, "oversized or empty file")
    raw = file.read_bytes()
    if file.suffix != '.gz':
        return raw
    stream = zlib.decompressobj(16 + zlib.MAX_WBITS)
    data = stream.decompress(raw, MAX_STEPS+1)
    require(len(data) <= MAX_STEPS and stream.eof and not stream.unused_data,
            "expected one complete gzip member and no trailing bytes")
    return data


def main():
    ap = ArgumentParser(description=__doc__)
    ap.add_argument('--k', type=int, choices=TARGETS, required=True)
    ap.add_argument('path', type=Path, nargs='?')
    ap.add_argument('--native', type=Path, help='also check distinctness, use check.cpp for primality')
    args = ap.parse_args()
    k = args.k
    tip, limit, _ = TARGETS[k]
    official = args.path is None
    info = json.loads((HERE / f'k{k}.json').read_bytes()) if official else {}
    data = unpack(args.path or HERE / f'k{k}.steps.gz')
    require(sum(a*a for a in tip) == limit, "endpoint norm")
    digest = sha256(data).hexdigest()
    if official:
        require(info['k'] == k and info['end'] == list(tip), "metadata mismatch")
        require(info['sha256'] == digest, "unexpected walk")
    facts = track(data, k=k, geometry_only=bool(args.native))
    if args.native:
        job = subprocess.run([str(args.native.resolve()), str(k)], input=data, stdout=subprocess.PIPE, check=True)
        extra = json.loads(job.stdout)
        require(extra.pop('distinct') == len(data)+1 and extra == facts, "native check differs")
        print("All the landings are distinct.")
    if official:
        require(info['facts'] == facts, "changed counts")
    print("SHA-256", digest)
    print(json.dumps(facts, sort_keys=True))
    print(f"Checked {len(data)+1:,} prime landings from (1, 1) to {tip}.")
    print("This is a lower bound. The walk proves nothing about more distant primes.")


if __name__ == '__main__':
    main()
