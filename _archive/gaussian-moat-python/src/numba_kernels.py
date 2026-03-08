"""Numba-compiled kernels for BandProcessor hot paths."""

from __future__ import annotations

import numpy as np

try:
    import numba
except ImportError:  # pragma: no cover
    class _NumbaFallback:
        @staticmethod
        def njit(*args, **kwargs):
            if args and callable(args[0]) and len(args) == 1 and not kwargs:
                return args[0]

            def _decorate(func):
                return func

            return _decorate

    numba = _NumbaFallback()


COORD_SCALE = np.int64(10**9)
HASH_EMPTY = np.int64(-1)


@numba.njit(cache=True)
def uf_find(parent: np.ndarray, x: int) -> int:
    """Find root with path halving."""
    while parent[x] != x:
        parent[x] = parent[parent[x]]
        x = parent[x]
    return x


@numba.njit(cache=True)
def uf_union(
    parent: np.ndarray,
    rank: np.ndarray,
    size: np.ndarray,
    x: int,
    y: int,
    new_root: int,
) -> int:
    """Union components and return resulting root.

    Pass new_root >= 0 to force that root when valid; pass -1 for rank-based union.
    """
    root_x = uf_find(parent, x)
    root_y = uf_find(parent, y)

    if root_x == root_y:
        return root_x

    if new_root >= 0:
        if new_root == root_x:
            keep = root_x
            other = root_y
        elif new_root == root_y:
            keep = root_y
            other = root_x
        else:
            keep = root_x
            other = root_y

        parent[other] = keep
        size[keep] = size[root_x] + size[root_y]
        if rank[other] > rank[keep]:
            rank[keep] = rank[other]
        return keep

    rank_x = rank[root_x]
    rank_y = rank[root_y]
    if rank_x < rank_y:
        tmp = root_x
        root_x = root_y
        root_y = tmp
        tmp = rank_x
        rank_x = rank_y
        rank_y = tmp

    parent[root_y] = root_x
    size[root_x] = size[root_x] + size[root_y]
    if rank_x == rank_y:
        rank[root_x] = rank[root_x] + 1
    return root_x


@numba.njit(cache=True)
def compute_neighbor_coords(
    a: int,
    b: int,
    offsets_arr: np.ndarray,
    out_a: np.ndarray,
    out_b: np.ndarray,
) -> int:
    """Compute unique canonical first-octant neighbor coordinates.

    Enumerates all 8 associates of (a, b), applies all offsets, canonicalizes, and
    writes unique coordinates to (out_a, out_b). Returns written count.
    """
    count = 0
    n_offsets = offsets_arr.shape[0]

    for assoc_idx in range(8):
        if assoc_idx == 0:
            sa = a
            sb = b
        elif assoc_idx == 1:
            sa = a
            sb = -b
        elif assoc_idx == 2:
            sa = -a
            sb = b
        elif assoc_idx == 3:
            sa = -a
            sb = -b
        elif assoc_idx == 4:
            sa = b
            sb = a
        elif assoc_idx == 5:
            sa = b
            sb = -a
        elif assoc_idx == 6:
            sa = -b
            sb = a
        else:
            sa = -b
            sb = -a

        for i in range(n_offsets):
            nx = sa + offsets_arr[i, 0]
            ny = sb + offsets_arr[i, 1]

            if nx >= 0:
                ax = nx
            else:
                ax = -nx

            if ny >= 0:
                ay = ny
            else:
                ay = -ny

            if ay > ax:
                tmp = ax
                ax = ay
                ay = tmp

            found = False
            for j in range(count):
                if out_a[j] == ax and out_b[j] == ay:
                    found = True
                    break

            if not found:
                out_a[count] = ax
                out_b[count] = ay
                count += 1

    return count


# ── Hash table operations ──────────────────────────────────────────────
# Open-addressing hash table with linear probing.
# ht_keys[i] = encoded key (or HASH_EMPTY if slot empty)
# ht_node_ids[i] = node_id for that key
# ht_next[i] = index of next entry with same key (chaining within table),
#               or -1 if no more entries
# This handles duplicate keys (multiple primes at same canonical coord).

@numba.njit(cache=True)
def _ht_hash(key: int, capacity: int) -> int:
    """Hash an int64 key to a table slot."""
    # Fibonacci hashing — all operations in uint64, cast to int at end
    h = np.uint64(key) * np.uint64(11400714819323198485)
    slot = int(np.int64(h % np.uint64(capacity)))
    return slot


@numba.njit(cache=True)
def ht_insert(
    ht_keys: np.ndarray,
    ht_node_ids: np.ndarray,
    ht_next: np.ndarray,
    capacity: int,
    key: int,
    node_id: int,
) -> None:
    """Insert a (key, node_id) pair into the hash table."""
    h = _ht_hash(key, capacity)
    # Find a free slot using linear probing
    for _ in range(capacity):
        if ht_keys[h] == HASH_EMPTY:
            # Empty slot — insert here
            ht_keys[h] = key
            ht_node_ids[h] = node_id
            ht_next[h] = -1
            return
        if ht_keys[h] == key:
            # Same key exists — chain to end of this key's list
            cur = h
            while ht_next[cur] != -1:
                cur = ht_next[cur]
            # Find next free slot for chaining
            free = (h + 1) % capacity
            for _ in range(capacity):
                if ht_keys[free] == HASH_EMPTY:
                    ht_keys[free] = key
                    ht_node_ids[free] = node_id
                    ht_next[free] = -1
                    ht_next[cur] = free
                    return
                free = (free + 1) % capacity
            return  # table full (shouldn't happen with proper sizing)
        h = (h + 1) % capacity


@numba.njit(cache=True)
def ht_remove(
    ht_keys: np.ndarray,
    ht_node_ids: np.ndarray,
    ht_next: np.ndarray,
    capacity: int,
    key: int,
    node_id: int,
) -> None:
    """Remove a specific (key, node_id) pair from the hash table."""
    h = _ht_hash(key, capacity)
    for _ in range(capacity):
        if ht_keys[h] == HASH_EMPTY:
            return  # not found
        if ht_keys[h] == key:
            # Found a chain with this key. Walk the chain to find our node_id.
            prev = -1
            cur = h
            while cur != -1:
                if ht_keys[cur] == key and ht_node_ids[cur] == node_id:
                    # Found it. Remove from chain.
                    if prev == -1:
                        # First in chain
                        nxt = ht_next[cur]
                        if nxt == -1:
                            # Only entry — just clear slot
                            ht_keys[cur] = HASH_EMPTY
                            ht_node_ids[cur] = -1
                            ht_next[cur] = -1
                        else:
                            # Copy next into this slot and clear next
                            ht_keys[cur] = ht_keys[nxt]
                            ht_node_ids[cur] = ht_node_ids[nxt]
                            ht_next[cur] = ht_next[nxt]
                            ht_keys[nxt] = HASH_EMPTY
                            ht_node_ids[nxt] = -1
                            ht_next[nxt] = -1
                    else:
                        # Not first — unlink from chain
                        ht_next[prev] = ht_next[cur]
                        ht_keys[cur] = HASH_EMPTY
                        ht_node_ids[cur] = -1
                        ht_next[cur] = -1
                    return
                prev = cur
                cur = ht_next[cur]
            return  # key found but not this node_id
        h = (h + 1) % capacity


@numba.njit(cache=True)
def add_prime_core(
    a: int,
    b: int,
    norm: int,
    node_id: int,
    offsets_arr: np.ndarray,
    neighbor_out_a: np.ndarray,
    neighbor_out_b: np.ndarray,
    ht_keys: np.ndarray,
    ht_node_ids: np.ndarray,
    ht_next: np.ndarray,
    ht_capacity: int,
    active: np.ndarray,
    uf_parent: np.ndarray,
    uf_rank: np.ndarray,
    uf_size: np.ndarray,
) -> None:
    """Core of add_prime: compute neighbors, look up in hash table, merge.

    Runs entirely in compiled code — no Python overhead per prime.
    """
    # Compute canonical neighbor coordinates
    count = compute_neighbor_coords(a, b, offsets_arr, neighbor_out_a, neighbor_out_b)

    # For each neighbor, look up in hash table and merge
    for i in range(count):
        na = neighbor_out_a[i]
        nb = neighbor_out_b[i]
        key = na * COORD_SCALE + nb

        h = _ht_hash(key, ht_capacity)
        for _ in range(ht_capacity):
            if ht_keys[h] == HASH_EMPTY:
                break  # not found
            if ht_keys[h] == key:
                # Walk chain for this key
                cur = h
                while cur != -1:
                    if ht_keys[cur] == key:
                        neighbor_id = ht_node_ids[cur]
                        if active[neighbor_id]:
                            uf_union(uf_parent, uf_rank, uf_size,
                                     neighbor_id, node_id, node_id)
                    cur = ht_next[cur]
                break
            h = (h + 1) % ht_capacity

    # Insert this prime into hash table
    prime_key = np.int64(a) * COORD_SCALE + np.int64(b)
    ht_insert(ht_keys, ht_node_ids, ht_next, ht_capacity, prime_key, node_id)


@numba.njit(cache=True)
def process_neighbor_matches(
    neighbor_keys: np.ndarray,
    positions: np.ndarray,
    band_keys: np.ndarray,
    band_node_ids: np.ndarray,
    band_size: int,
    active: np.ndarray,
    uf_parent: np.ndarray,
    uf_rank: np.ndarray,
    uf_size: np.ndarray,
    node_id: int,
) -> None:
    """Look up neighbor keys in sorted band and merge matching components."""
    count = neighbor_keys.shape[0]
    for i in range(count):
        pos = positions[i]
        if pos >= band_size:
            continue
        target_key = neighbor_keys[i]
        j = pos
        while j < band_size and band_keys[j] == target_key:
            neighbor_id = band_node_ids[j]
            if active[neighbor_id]:
                uf_union(uf_parent, uf_rank, uf_size, neighbor_id, node_id, node_id)
            j += 1


def warmup() -> None:
    """Trigger JIT compilation for all kernels."""
    parent = np.array([0, 1, 2], dtype=np.int64)
    rank = np.zeros(3, dtype=np.int64)
    size = np.ones(3, dtype=np.int64)

    _ = uf_find(parent, 0)
    _ = uf_union(parent, rank, size, 0, 1, -1)

    offsets = np.array([[1, 0], [0, 1]], dtype=np.int64)
    out_a = np.empty(16, dtype=np.int64)
    out_b = np.empty(16, dtype=np.int64)
    _ = compute_neighbor_coords(1, 1, offsets, out_a, out_b)

    # Warmup process_neighbor_matches
    keys = np.array([1000000001], dtype=np.int64)
    positions = np.array([0], dtype=np.int64)
    band_k = np.array([1000000001], dtype=np.int64)
    band_n = np.array([0], dtype=np.int64)
    active_arr = np.array([True], dtype=np.bool_)
    _ = process_neighbor_matches(
        keys, positions, band_k, band_n, 1, active_arr, parent, rank, size, 1
    )

    # Warmup hash table operations
    cap = 16
    ht_k = np.full(cap, HASH_EMPTY, dtype=np.int64)
    ht_n = np.full(cap, -1, dtype=np.int64)
    ht_nx = np.full(cap, -1, dtype=np.int64)
    ht_insert(ht_k, ht_n, ht_nx, cap, np.int64(1000000001), 0)
    ht_remove(ht_k, ht_n, ht_nx, cap, np.int64(1000000001), 0)

    # Warmup add_prime_core
    parent2 = np.array([0, 1, 2, 3, 4], dtype=np.int64)
    rank2 = np.zeros(5, dtype=np.int64)
    size2 = np.ones(5, dtype=np.int64)
    active2 = np.ones(5, dtype=np.bool_)
    ht_k2 = np.full(32, HASH_EMPTY, dtype=np.int64)
    ht_n2 = np.full(32, -1, dtype=np.int64)
    ht_nx2 = np.full(32, -1, dtype=np.int64)
    add_prime_core(
        1, 1, 2, 0, offsets, out_a, out_b,
        ht_k2, ht_n2, ht_nx2, 32,
        active2, parent2, rank2, size2,
    )
