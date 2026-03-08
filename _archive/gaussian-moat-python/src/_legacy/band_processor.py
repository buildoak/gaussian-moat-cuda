"""Band-region connectivity processor for Tsuchimura-style moat solving."""

from __future__ import annotations

import bisect
import math

from .union_find import UnionFind


class BandProcessor:
    """Manage the active band and component merges for Gaussian primes.

    The band region is:
    B_n = {z in first octant : current_norm - k <= |z| <= current_norm}
    where |z| = sqrt(a^2 + b^2) and k = sqrt(k_squared).
    """

    def __init__(self, k_squared: int):
        """Initialize band processor for a given squared step size."""
        self.k_squared = int(k_squared)
        self.k = math.sqrt(self.k_squared)

        self.uf = UnionFind()

        # Imaginary-part buckets: b -> sorted list of (a, node_id, norm).
        self.band: dict[int, list[tuple[int, int, int]]] = {}

        # Active nodes in the current band: node_id -> (a, b, norm).
        self.primes: dict[int, tuple[int, int, int]] = {}

        # Node ID of the first prime added (expected to be 1+i in stream order).
        self.origin_node_id: int | None = None
        self.origin_root_id: int | None = None
        self._origin_root_evicted = False

        self._next_id = 0
        self.offsets = self._compute_offsets()
        self.current_max_norm = 0

    def _compute_offsets(self) -> list[tuple[int, int]]:
        """Return all non-zero (da, db) with da^2 + db^2 <= k_squared."""
        k_int = math.isqrt(self.k_squared)
        offsets: list[tuple[int, int]] = []
        for da in range(-k_int, k_int + 1):
            for db in range(-k_int, k_int + 1):
                if da == 0 and db == 0:
                    continue
                if da * da + db * db > self.k_squared:
                    continue
                offsets.append((da, db))
        return offsets

    def _neighbor_ids_at(self, a: int, b: int) -> list[int]:
        """Return active node IDs at coordinate (a, b), if present."""
        bucket = self.band.get(b)
        if bucket is None:
            return []

        ids: list[int] = []
        idx = bisect.bisect_left(bucket, (a,))
        while idx < len(bucket) and bucket[idx][0] == a:
            ids.append(bucket[idx][1])
            idx += 1
        return ids

    @staticmethod
    def _canonical_first_octant(x: int, y: int) -> tuple[int, int]:
        """Map any lattice point to canonical first-octant coordinates."""
        ax = abs(x)
        ay = abs(y)
        if ay > ax:
            ax, ay = ay, ax
        return ax, ay

    @staticmethod
    def _associates(a: int, b: int) -> set[tuple[int, int]]:
        """Return all associates (sign/swap orbit) for z = a + bi."""
        return {
            (a, b),
            (a, -b),
            (-a, b),
            (-a, -b),
            (b, a),
            (b, -a),
            (-b, a),
            (-b, -a),
        }

    def add_prime(self, a: int, b: int, norm: int) -> int:
        """Add a Gaussian prime and merge its component with all neighbors.

        Returns the assigned node ID.
        """
        node_id = self._next_id
        self._next_id += 1

        self.uf.make_set(node_id)
        self.primes[node_id] = (a, b, norm)

        if self.origin_node_id is None:
            self.origin_node_id = node_id
            self.origin_root_id = node_id

        neighbors_found: set[int] = set()

        neighbor_coords: set[tuple[int, int]] = set()
        for sa, sb in self._associates(a, b):
            for da, db in self.offsets:
                nx = sa + da
                ny = sb + db
                neighbor_coords.add(self._canonical_first_octant(nx, ny))

        for na, nb in neighbor_coords:
            for neighbor_id in self._neighbor_ids_at(na, nb):
                if neighbor_id in neighbors_found:
                    continue
                touches_origin = False
                if self.origin_root_id is not None and self.origin_root_id in self.uf:
                    neighbor_root = self.uf.find(neighbor_id)
                    node_root = self.uf.find(node_id)
                    touches_origin = (
                        neighbor_root == self.origin_root_id
                        or node_root == self.origin_root_id
                    )
                neighbors_found.add(neighbor_id)
                self.uf.union(neighbor_id, node_id, new_root=node_id)
                if touches_origin:
                    self.origin_root_id = node_id

        bucket = self.band.setdefault(b, [])
        bisect.insort(bucket, (a, node_id, norm))

        if norm > self.current_max_norm:
            self.current_max_norm = norm
        self._evict()

        return node_id

    def _evict(self) -> None:
        """Evict nodes with norm below the current band minimum."""
        if self.current_max_norm <= 0:
            return

        min_radius = math.sqrt(self.current_max_norm) - self.k
        if min_radius <= 0:
            return
        min_norm = min_radius * min_radius

        to_remove: list[tuple[int, int, int]] = []
        for node_id, (a, b, norm) in self.primes.items():
            if norm < min_norm:
                to_remove.append((node_id, a, b))

        for node_id, a, b in to_remove:
            bucket = self.band.get(b)
            if bucket is not None:
                idx = bisect.bisect_left(bucket, (a,))
                while idx < len(bucket):
                    entry_a, entry_id, _ = bucket[idx]
                    if entry_a > a:
                        break
                    if entry_a == a and entry_id == node_id:
                        bucket.pop(idx)
                        break
                    idx += 1
                if not bucket:
                    self.band.pop(b, None)

            self.primes.pop(node_id, None)
            if self.origin_root_id == node_id:
                self._origin_root_evicted = True
            if node_id in self.uf:
                self.uf.remove(node_id)

    def is_origin_trapped(self) -> bool:
        """Return True once the origin component has left the active band."""
        if self.origin_root_id is None:
            return False
        if self._origin_root_evicted:
            return True
        if self.origin_root_id not in self.uf:
            return True
        if self.origin_root_id not in self.primes:
            return True
        return False

    def origin_component_size(self) -> int:
        """Return size of the origin component while it remains active."""
        if self.origin_root_id is None:
            return 0
        if self._origin_root_evicted:
            return 0
        if self.origin_root_id not in self.uf:
            return 0
        return self.uf.component_size(self.origin_root_id)

    def band_size(self) -> int:
        """Return number of active primes in the current band."""
        return len(self.primes)
