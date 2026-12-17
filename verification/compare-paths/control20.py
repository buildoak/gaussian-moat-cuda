# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""A second full K=20 check using Python, Eratosthenes and GCD only."""

from hashlib import sha256
from io import BytesIO
from math import gcd, isqrt, prod
from pathlib import Path
import struct
import sys
from zipfile import ZipFile

from compare import CLAIMS, SMALL, pinned, require


def control(root):
    target, count, digest = CLAIMS[20]
    cap = sum(x * x for x in target)
    limit = isqrt(cap)
    sieve = bytearray([1]) * (limit + 1)
    sieve[:2] = b"\0\0"
    for p in range(2, isqrt(limit) + 1):
        if sieve[p]:
            for n in range(p * p, limit + 1, p):
                sieve[n] = 0
    # Every composite up to cap has a prime factor at most limit.
    product = prod(n for n in range(limit + 1) if sieve[n])

    def prime(n):
        return bool(sieve[n]) if n <= limit else gcd(product, n) == 1

    # This separate decoder exploits fixed 128-byte headers in the pinned
    # K=20 input. compare.py also checks the full metadata and array types.
    with ZipFile(pinned(root, SMALL)) as z:
        packed = z.read("path/r20/r20_path_compact.npz")
    with ZipFile(BytesIO(packed)) as arrays:
        a, b = struct.unpack("<II", arrays.read("start.npy")[128:])
        indices = arrays.read("steps.npy")[128:]
        moves = list(struct.iter_unpack("bb", arrays.read("offsets.npy")[128:]))
    require((a, b) == (1, 1) and len(indices) + 1 == count, "start or length")
    text = sha256(b"1,1\n")
    for i in indices:
        dx, dy = moves[i]
        require(1 <= dx * dx + dy * dy <= 20, "jump")
        a += dx
        b += dy
        n = a * a + b * b
        require(0 <= b <= a and n <= cap, "coordinates")
        require(prime(n) if b else a % 4 == 3 and prime(a), "primality")
        text.update(f"{a},{b}\n".encode("ascii"))
    require([a, b] == target and text.hexdigest() == digest, "target or hash")
    print(f"K=20 verified by GCD with the product of {sum(sieve)} primes <= {limit}")


if __name__ == "__main__":
    control(Path(sys.argv[1]))
