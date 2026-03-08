"""Gaussian prime stream generation in first-octant norm order."""

from __future__ import annotations

import heapq
from collections.abc import Iterator

from .math_utils import cornacchia
from .rational_sieve import prime_stream


class GaussianPrimeStream:
    """Generate first-octant Gaussian primes in ascending norm order."""

    def __init__(self, max_norm: int):
        """Initialize stream for primes with norm <= max_norm."""
        self.max_norm = int(max_norm)

    def __iter__(self) -> Iterator[tuple[int, int, int]]:
        """Yield (a, b, norm) tuples in ascending norm order."""
        if self.max_norm < 2:
            return

        heap: list[tuple[int, int, int]] = []

        for p in prime_stream(self.max_norm):
            while heap and heap[0][0] < p:
                norm, a, b = heapq.heappop(heap)
                yield a, b, norm

            if p == 2:
                heapq.heappush(heap, (2, 1, 1))
                continue

            mod = p % 4
            if mod == 1:
                a, b = cornacchia(p)
                heapq.heappush(heap, (p, a, b))
            elif mod == 3:
                norm = p * p
                if norm <= self.max_norm:
                    heapq.heappush(heap, (norm, p, 0))

        while heap:
            norm, a, b = heapq.heappop(heap)
            yield a, b, norm
