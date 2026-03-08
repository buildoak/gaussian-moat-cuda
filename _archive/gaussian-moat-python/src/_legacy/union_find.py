"""Union-Find (Disjoint Set Union) for sparse Gaussian moat node IDs."""

from __future__ import annotations


class UnionFind:
    """Disjoint set union with path compression and union by rank.

    Adapted for Tsuchimura's arborescence model: on merge, the caller can
    specify which element becomes the new root.
    """

    def __init__(self) -> None:
        """Initialize empty dict-based storage for sparse/large node IDs."""
        self.parent: dict[int, int] = {}
        self.rank: dict[int, int] = {}
        self.size: dict[int, int] = {}

    def make_set(self, x: int) -> None:
        """Create singleton set for element x."""
        self.parent[x] = x
        self.rank[x] = 0
        self.size[x] = 1

    def find(self, x: int) -> int:
        """Find root with path compression (path halving)."""
        while self.parent[x] != x:
            self.parent[x] = self.parent[self.parent[x]]
            x = self.parent[x]
        return x

    def union(self, x: int, y: int, new_root: int | None = None) -> int:
        """Merge sets containing x and y and return the new root."""
        root_x = self.find(x)
        root_y = self.find(y)

        if root_x == root_y:
            return root_x

        if new_root is not None:
            if new_root == root_x:
                keep, other = root_x, root_y
            elif new_root == root_y:
                keep, other = root_y, root_x
            else:
                raise ValueError("new_root must be one of the component roots")
            self.parent[other] = keep
            self.size[keep] = self.size[root_x] + self.size[root_y]
            self.rank[keep] = max(self.rank[root_x], self.rank[root_y])
            self.size.pop(other, None)
            return keep

        rank_x = self.rank[root_x]
        rank_y = self.rank[root_y]
        if rank_x < rank_y:
            root_x, root_y = root_y, root_x
            rank_x, rank_y = rank_y, rank_x

        self.parent[root_y] = root_x
        self.size[root_x] = self.size[root_x] + self.size[root_y]
        self.size.pop(root_y, None)
        if rank_x == rank_y:
            self.rank[root_x] += 1
        return root_x

    def component_size(self, x: int) -> int:
        """Return size of the component containing x."""
        return self.size[self.find(x)]

    def remove(self, x: int) -> None:
        """Remove element x from active storage.

        Eviction in Tsuchimura's algorithm is expected to happen only for
        non-root elements; for safety we just remove keys from dicts.
        """
        if x not in self.parent:
            return
        self.parent.pop(x, None)
        self.rank.pop(x, None)
        self.size.pop(x, None)

    def __len__(self) -> int:
        """Return number of active elements."""
        return len(self.parent)

    def __contains__(self, x: int) -> bool:
        """Check whether x exists in active storage."""
        return x in self.parent
