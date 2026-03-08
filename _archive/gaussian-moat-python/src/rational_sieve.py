from __future__ import annotations

from collections.abc import Iterator

import numpy as np

try:
    from .math_utils import isqrt
except ImportError:  # pragma: no cover - fallback for early bootstrapping
    from math import isqrt


_BASE_PRIME_CACHE: dict[int, np.ndarray] = {}


def simple_sieve(limit: int) -> np.ndarray:
    """Return all primes <= limit using a basic NumPy Eratosthenes sieve."""
    if limit < 2:
        return np.array([], dtype=np.int64)

    sieve = np.ones(limit + 1, dtype=bool)
    sieve[:2] = False

    stop = isqrt(limit)
    for p in range(2, stop + 1):
        if sieve[p]:
            sieve[p * p : limit + 1 : p] = False

    return np.flatnonzero(sieve).astype(np.int64, copy=False)


class SegmentedSieve:
    """Generate primes up to max_val in contiguous segments."""

    def __init__(self, max_val: int):
        self.max_val = int(max_val)
        root = isqrt(self.max_val) if self.max_val > 0 else 0

        if root not in _BASE_PRIME_CACHE:
            _BASE_PRIME_CACHE[root] = simple_sieve(root)
        self.base_primes = _BASE_PRIME_CACHE[root]

        self.segment_size = max(1, min(1 << 18, root if root > 0 else 1))

    def __iter__(self) -> Iterator[np.ndarray]:
        if self.max_val < 2:
            return

        lo = 2
        limit = self.max_val + 1

        while lo < limit:
            hi = min(lo + self.segment_size, limit)
            segment = np.ones(hi - lo, dtype=bool)

            for p in self.base_primes:
                p = int(p)
                p2 = p * p
                if p2 >= hi:
                    break

                first = max(p2, ((lo + p - 1) // p) * p)
                segment[first - lo :: p] = False

            yield (np.flatnonzero(segment) + lo).astype(np.int64, copy=False)
            lo = hi


def prime_stream(max_val: int) -> Iterator[int]:
    """Yield primes up to max_val as individual Python ints."""
    for segment_primes in SegmentedSieve(max_val):
        for prime in segment_primes:
            yield int(prime)
