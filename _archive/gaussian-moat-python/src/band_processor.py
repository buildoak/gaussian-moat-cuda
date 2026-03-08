"""Band-region connectivity processor for Tsuchimura-style moat solving."""

from __future__ import annotations

import math

import numpy as np

from . import numba_kernels


INITIAL_CAPACITY = 200_000
_NUMBA_WARMED_UP = False


class _UfView:
    """Thin compatibility view for active-node UF queries."""

    def __init__(self, bp: BandProcessor):
        self._bp = bp

    def __contains__(self, x: int) -> bool:
        return self._bp._is_active_node(x)

    def find(self, x: int) -> int:
        return int(numba_kernels.uf_find(self._bp._uf_parent, int(x)))

    def component_size(self, x: int) -> int:
        root = int(numba_kernels.uf_find(self._bp._uf_parent, int(x)))
        return int(self._bp._uf_size[root])

    def __len__(self) -> int:
        return self._bp.band_size()


class _PrimesView:
    """Thin compatibility view for active-prime membership queries."""

    def __init__(self, bp: BandProcessor):
        self._bp = bp

    def __contains__(self, x: int) -> bool:
        return self._bp._is_active_node(x)

    def __len__(self) -> int:
        return self._bp.band_size()

    def __getitem__(self, node_id: int) -> tuple[int, int, int]:
        if not self._bp._is_active_node(node_id):
            raise KeyError(node_id)
        return (
            int(self._bp._node_a[node_id]),
            int(self._bp._node_b[node_id]),
            int(self._bp._node_norm[node_id]),
        )


class BandProcessor:
    """Manage the active band and component merges for Gaussian primes.

    The band region is:
    B_n = {z in first octant : current_norm - k <= |z| <= current_norm}
    where |z| = sqrt(a^2 + b^2) and k = sqrt(k_squared).
    """

    def __init__(self, k_squared: int, use_torch: bool = False):
        """Initialize band processor for a given squared step size."""
        self.k_squared = int(k_squared)
        self.k = math.sqrt(self.k_squared)

        self._capacity = INITIAL_CAPACITY
        self._size = 0
        self._next_id = 0
        self._evict_ptr = 0

        self._node_a = np.empty(self._capacity, dtype=np.int64)
        self._node_b = np.empty(self._capacity, dtype=np.int64)
        self._node_norm = np.empty(self._capacity, dtype=np.int64)
        self._active = np.zeros(self._capacity, dtype=np.bool_)

        self._uf_parent = np.empty(self._capacity, dtype=np.int64)
        self._uf_rank = np.zeros(self._capacity, dtype=np.int64)
        self._uf_size = np.zeros(self._capacity, dtype=np.int64)

        # Coordinate index for active band nodes: (a, b) -> [node_id, ...].
        self._coord_to_ids: dict[tuple[int, int], list[int]] = {}

        # Numba hash table for spatial index (replaces dict for hot path).
        # Size with 4x load factor headroom for the expected peak band.
        self._ht_capacity = max(4096, INITIAL_CAPACITY * 4)
        self._ht_keys = np.full(self._ht_capacity, numba_kernels.HASH_EMPTY, dtype=np.int64)
        self._ht_node_ids = np.full(self._ht_capacity, -1, dtype=np.int64)
        self._ht_next = np.full(self._ht_capacity, -1, dtype=np.int64)
        self._ht_count = 0

        # Public compatibility views.
        self.uf = _UfView(self)
        self.primes = _PrimesView(self)

        # Kept for backward compatibility with tests.
        self.offsets = self._compute_offsets()
        self._offsets_arr = np.array(self.offsets, dtype=np.int64)

        max_neighbors = max(1, self._offsets_arr.shape[0] * 8)
        self._neighbor_out_a = np.empty(max_neighbors, dtype=np.int64)
        self._neighbor_out_b = np.empty(max_neighbors, dtype=np.int64)

        # Node ID of the first prime added (expected to be 1+i in stream order).
        self.origin_node_id: int | None = None
        self.origin_root_id: int | None = None
        self._origin_root_evicted = False

        self.current_max_norm = 0

        global _NUMBA_WARMED_UP
        if not _NUMBA_WARMED_UP:
            numba_kernels.warmup()
            _NUMBA_WARMED_UP = True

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

    def _is_active_node(self, node_id: int) -> bool:
        return 0 <= int(node_id) < self._size and bool(self._active[int(node_id)])

    def _ensure_capacity(self) -> None:
        if self._size < self._capacity:
            return

        new_capacity = self._capacity * 2
        grow_by = new_capacity - self._capacity

        self._node_a = np.concatenate((self._node_a, np.empty(grow_by, dtype=np.int64)))
        self._node_b = np.concatenate((self._node_b, np.empty(grow_by, dtype=np.int64)))
        self._node_norm = np.concatenate(
            (self._node_norm, np.empty(grow_by, dtype=np.int64))
        )
        self._active = np.concatenate((self._active, np.zeros(grow_by, dtype=np.bool_)))

        self._uf_parent = np.concatenate(
            (self._uf_parent, np.empty(grow_by, dtype=np.int64))
        )
        self._uf_rank = np.concatenate(
            (self._uf_rank, np.zeros(grow_by, dtype=np.int64))
        )
        self._uf_size = np.concatenate(
            (self._uf_size, np.zeros(grow_by, dtype=np.int64))
        )

        self._capacity = new_capacity

    def _maybe_rehash(self) -> None:
        """Rebuild the hash table if it's too full (>50% load).

        With lazy eviction, stale (inactive) entries accumulate. This rebuilds
        the table with only active entries, effectively garbage-collecting stale
        entries and potentially shrinking the effective load.
        """
        if self._ht_count * 2 < self._ht_capacity:
            return

        old_keys = self._ht_keys
        old_node_ids = self._ht_node_ids
        old_cap = self._ht_capacity

        # Determine new capacity: at least 4x the active band size
        active_count = self._size - self._evict_ptr
        new_cap = max(old_cap, active_count * 4, 4096)
        # Ensure power of 2 for good hash distribution
        p = 4096
        while p < new_cap:
            p *= 2
        new_cap = p

        self._ht_capacity = new_cap
        self._ht_keys = np.full(new_cap, numba_kernels.HASH_EMPTY, dtype=np.int64)
        self._ht_node_ids = np.full(new_cap, -1, dtype=np.int64)
        self._ht_next = np.full(new_cap, -1, dtype=np.int64)
        self._ht_count = 0

        # Re-insert only active entries
        for i in range(old_cap):
            if old_keys[i] != numba_kernels.HASH_EMPTY:
                nid = old_node_ids[i]
                if self._active[nid]:
                    numba_kernels.ht_insert(
                        self._ht_keys, self._ht_node_ids, self._ht_next,
                        self._ht_capacity, old_keys[i], nid,
                    )
                    self._ht_count += 1

    def add_prime(self, a: int, b: int, norm: int) -> int:
        """Add a Gaussian prime and merge its component with all neighbors.

        Returns the assigned node ID.
        """
        self._ensure_capacity()

        node_id = self._size
        self._size += 1
        self._next_id = self._size

        self._node_a[node_id] = a
        self._node_b[node_id] = b
        self._node_norm[node_id] = norm

        self._uf_parent[node_id] = node_id
        self._uf_rank[node_id] = 0
        self._uf_size[node_id] = 1
        self._active[node_id] = True

        if self.origin_node_id is None:
            self.origin_node_id = node_id
            self.origin_root_id = node_id

        # Core: compute neighbors, look up in hash table, merge — all in Numba.
        numba_kernels.add_prime_core(
            int(a),
            int(b),
            int(norm),
            node_id,
            self._offsets_arr,
            self._neighbor_out_a,
            self._neighbor_out_b,
            self._ht_keys,
            self._ht_node_ids,
            self._ht_next,
            self._ht_capacity,
            self._active,
            self._uf_parent,
            self._uf_rank,
            self._uf_size,
        )
        self._ht_count += 1

        # Track origin root after merges — single uf_find for the origin
        if self.origin_root_id is not None and not self._origin_root_evicted:
            self.origin_root_id = int(
                numba_kernels.uf_find(self._uf_parent, self.origin_root_id)
            )

        if norm > self.current_max_norm:
            self.current_max_norm = norm
        self._evict()

        # Check if hash table needs rehashing
        self._maybe_rehash()

        return node_id

    def _evict(self) -> None:
        """Evict nodes with norm below the current band minimum.

        Uses lazy eviction: only marks nodes inactive. The hash table retains
        stale entries which are ignored during lookup (add_prime_core checks
        active[]), and cleaned up during periodic rehash.
        """
        if self.current_max_norm <= 0:
            return

        min_radius = math.sqrt(self.current_max_norm) - self.k
        if min_radius <= 0:
            return
        min_norm = min_radius * min_radius

        while self._evict_ptr < self._size and self._node_norm[self._evict_ptr] < min_norm:
            node_id = self._evict_ptr
            self._active[node_id] = False

            if self.origin_root_id == node_id:
                self._origin_root_evicted = True

            self._evict_ptr += 1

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
        root = int(numba_kernels.uf_find(self._uf_parent, self.origin_root_id))
        return int(self._uf_size[root])

    def band_size(self) -> int:
        """Return number of active primes in the current band."""
        return self._size - self._evict_ptr
