"""Tests for UnionFind used in Gaussian moat solving."""

from __future__ import annotations

import random

from src.union_find import UnionFind


class _ReferenceDSU:
    """Simple reference DSU for large randomized consistency testing."""

    def __init__(self, n: int) -> None:
        self.parent = list(range(n))
        self.size = [1] * n

    def find(self, x: int) -> int:
        while self.parent[x] != x:
            self.parent[x] = self.parent[self.parent[x]]
            x = self.parent[x]
        return x

    def union(self, a: int, b: int) -> int:
        ra = self.find(a)
        rb = self.find(b)
        if ra == rb:
            return ra
        if self.size[ra] < self.size[rb]:
            ra, rb = rb, ra
        self.parent[rb] = ra
        self.size[ra] += self.size[rb]
        return ra

    def component_size(self, x: int) -> int:
        return self.size[self.find(x)]


def test_basic_singletons() -> None:
    uf = UnionFind()
    for i in range(5):
        uf.make_set(i)

    assert len(uf) == 5
    for i in range(5):
        assert i in uf
        assert uf.find(i) == i
        assert uf.component_size(i) == 1


def test_union_two_elements() -> None:
    uf = UnionFind()
    uf.make_set(1)
    uf.make_set(2)

    root = uf.union(1, 2)
    assert uf.find(1) == root
    assert uf.find(2) == root
    assert uf.component_size(1) == 2
    assert uf.component_size(2) == 2


def test_union_with_new_root() -> None:
    uf = UnionFind()
    uf.make_set(10)
    uf.make_set(20)

    root = uf.union(10, 20, new_root=20)
    assert root == 20
    assert uf.find(10) == 20
    assert uf.find(20) == 20
    assert uf.component_size(10) == 2


def test_chain_of_unions_all_same_root() -> None:
    uf = UnionFind()
    for i in range(6):
        uf.make_set(i)

    root = 0
    for i in range(1, 6):
        root = uf.union(root, i, new_root=i)
        assert root == i

    for i in range(6):
        assert uf.find(i) == 5
        assert uf.component_size(i) == 6


def test_path_compression_path_halving() -> None:
    uf = UnionFind()
    for i in range(5):
        uf.make_set(i)

    # Build a deep parent chain manually: 4 -> 3 -> 2 -> 1 -> 0.
    uf.parent[0] = 0
    uf.parent[1] = 0
    uf.parent[2] = 1
    uf.parent[3] = 2
    uf.parent[4] = 3
    uf.size[0] = 5

    assert uf.find(4) == 0
    assert uf.parent[4] == 2
    assert uf.parent[2] == 0
    assert uf.parent[3] == 2

    # A second find shortens further.
    assert uf.find(4) == 0
    assert uf.parent[4] == 0


def test_component_size_tracking_multiple_merges() -> None:
    uf = UnionFind()
    for i in range(6):
        uf.make_set(i)

    uf.union(0, 1)
    uf.union(2, 3)
    uf.union(0, 2)
    uf.union(4, 5)
    uf.union(0, 4)

    for i in range(6):
        assert uf.component_size(i) == 6


def test_remove_element() -> None:
    uf = UnionFind()
    uf.make_set(1)
    uf.make_set(2)
    uf.union(1, 2)

    uf.remove(2)
    assert 2 not in uf
    assert len(uf) == 1

    uf.remove(1)
    assert 1 not in uf
    assert len(uf) == 0


def test_large_randomized_consistency() -> None:
    n = 1000
    uf = UnionFind()
    ref = _ReferenceDSU(n)

    for i in range(n):
        uf.make_set(i)

    rng = random.Random(20260302)
    for _ in range(4000):
        a = rng.randrange(n)
        b = rng.randrange(n)
        uf.union(a, b)
        ref.union(a, b)

    groups: dict[int, list[int]] = {}
    for i in range(n):
        groups.setdefault(ref.find(i), []).append(i)

    seen_roots: set[int] = set()
    for members in groups.values():
        representative = members[0]
        uf_root = uf.find(representative)
        seen_roots.add(uf_root)

        for x in members:
            assert uf.find(x) == uf_root
        assert uf.component_size(representative) == len(members)

    assert len(seen_roots) == len(groups)
