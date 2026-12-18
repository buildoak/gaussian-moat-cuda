"""Propose a spanning forest, six-by-six search bins and per-block counts.

Lean checks both directions of the claimed partition, including the fact
that every possible jump has been considered. The bins, trees and counts
only make checking cheaper. None of them is an input to the theorem.
"""
from __future__ import annotations

from collections import deque

import table

BLOCK = 32


def witnesses(t):
    n = len(t["prime_pos"])
    # Nine bins suffice for any jump of length at most six. The extra ring
    # of empty bins keeps even the corner cases in the same index space.
    bins = [[] for _ in range(47 * 47)]
    keys = []
    for i, p in enumerate(t["prime_pos"]):
        y, x = divmod(p, 269)
        b = 48 + x // 6 + 47 * (y // 6)
        bins[b].append(i)
        keys.append(b)
    packed = []
    for row in bins:
        table.require(len(row) <= 5, "bin overflow")
        packed.append(sum((i + 1) << (12 * k) for k, i in enumerate(row)))

    pts = [table.point(t, i) for i in range(n)]
    adj = [[] for _ in range(n)]
    for i, (x, y) in enumerate(pts):
        for dy in (-47, 0, 47):
            for dx in (-1, 0, 1):
                for j in bins[keys[i] + dy + dx]:
                    a, b = pts[j]
                    if j < i and (x - a)**2 + (y - b)**2 <= 36:
                        adj[i].append(j)
                        adj[j].append(i)

    parent = [None] * n
    depth = [0] * n
    for start in range(n):
        if parent[start] is not None:
            continue
        parent[start] = start
        queue = deque([start])
        while queue:
            i = queue.popleft()
            for j in adj[i]:
                if parent[j] is None:
                    parent[j] = i
                    depth[j] = depth[i] + 1
                    queue.append(j)
    forest = [p + (d << 12) for p, d in zip(parent, depth, strict=True)]
    degree = [sum(j < i for j in js) for i, js in enumerate(adj)]
    return packed, forest, degree


def blocks(t, degree, spec):
    checks = []
    roots = t["halo_roots"]
    nr = ne = 0
    for start in range(0, spec.sites, BLOCK):
        stop = min(start + BLOCK, spec.sites)
        r = sum(roots[i] == i for i in range(start, stop))
        e = sum(degree[start:stop])
        nr += r
        ne += e
        checks.append(f"private theorem checked{stop} : Report (List.range {stop}) {nr} {ne} :=\n"
                      f"  extend checked{start} {stop-start} {r} {e} (by decide +kernel)")
    table.require((nr, ne) == (spec.groups, spec.edges), "unexpected number of roots or edges")
    return "\n".join(checks)


def emit(directory, spec, t):
    packed, forest, degree = witnesses(t)
    return table.write(directory, spec, "Roots", BINS=table.chunks(packed),
                       FOREST=table.chunks(forest), BLOCKS=blocks(t, degree, spec))
