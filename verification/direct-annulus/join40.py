"""Independent contact replay at K=40 and K=36. Interior links come from the runs.

A contact packet keeps group numbers in column order. Recompute every ordinate
from the annulus instead of trusting a list of coordinates in the packet.
"""
from bisect import bisect_left, bisect_right
from functools import lru_cache
from hashlib import sha256
from math import isqrt
from struct import pack, unpack_from

from records import (COUNTS, CUTOFF, MAXIMUM, Case, digest, exact, fingerprint,
                     limit, member, original_bytes, require)

_member = lru_cache(maxsize=32768)(member)


def _rank(point):
    if point is None:
        return (0, 0, 0)
    x, y = point
    return (x*x+y*y, -x, -y)


def _row(case, row):
    require(case.k in (36, 40) and 1 <= case.inner < case.outer <= 10**9 and
            12 < case.outer-case.inner <= (600000 if case.k == 36 else 262144),
            "unsupported geometry")
    require(type(row) is dict, "expected a run record")
    first, end = row.get("x_begin"), row.get("x_end")
    require(type(first) is type(end) is int and 0 <= first <= end-6 <= case.stop-6
            and (first, end) != (0, case.stop), "expected partial interval")
    meta = dict(schema=f"direct{case.k}-superset-v1", k_sq=case.k, inner=case.inner, outer=case.outer,
                cutoff=CUTOFF, effective_cutoff=min(CUTOFF, case.inner**2-1), fermat_base=2,
                full_x_end=case.stop, scope="SLICE", nested=[], result="SLICE_ONLY",
                first_outer_without_candidate_crossing=None)
    require(set(row) == set(meta) | set(COUNTS) | {MAXIMUM, "farthest", "x_begin", "x_end"},
            "run record fields")
    exact({k: row[k] for k in meta}, meta, "partial geometry")
    require(all(type(row[k]) is int and row[k] >= 0 for k in (*COUNTS, MAXIMUM)),
            "invalid count")
    p = row["farthest"]
    if row["inner_sites"]:
        require(type(p) is list and len(p) == 2 and all(type(t) is int for t in p)
                and first <= p[0] < end and p[0] <= p[1]
                and case.inner**2 <= _rank(p)[0] <= case.outer**2 and _member(case, *p),
                "invalid partial maximum")
    else:
        require(p is None, "no inner site")
    exact(row[MAXIMUM], _rank(p)[0], "partial norm")
    return first, end


@lru_cache
def _divisors(cutoff):
    # Odd primes and a square root of -1 when there is one.
    return [(p, next((i for i in range(1, p) if (i*i+1) % p == 0), None))
            for p in range(3, cutoff+1, 2) if all(p % d for d in range(2, isqrt(p)+1))]


@lru_cache(maxsize=36)
def _column(case, x):
    """Increasing retained y values, including axis and diagonal exceptions."""
    lo = max(x, isqrt(case.inner**2-x*x-1)+1 if x < case.inner else 0)
    hi = isqrt(case.outer**2-x*x)
    if not x:
        prime = bytearray([1]) * (hi-lo+1)
        for d in range(2, isqrt(hi)+1):
            start = max(d*d, lo+(-lo) % d)
            if start <= hi:
                prime[start-lo::d] = bytes((hi-start)//d+1)
        return tuple(y for y in range(lo+(3-lo) % 4, hi+1, 4) if prime[y-lo])

    first = lo + ((1-x-lo) % 2)
    size = (hi-first)//2+1
    live = bytearray([1]) * size
    for p, root in _divisors(min(CUTOFF, case.inner**2-1)):
        if x % p == 0:
            residues = (0,)
        elif root is None:
            continue
        else:
            residues = (x*root, -x*root)
        for r in residues:
            j = (r-first)*pow(2, -1, p) % p
            if j < size:
                live[j::p] = bytes((size-1-j)//p+1)
    keep = [1] if x == lo == 1 else []
    for i, present in enumerate(live):
        if present:
            y = first+2*i
            n = x*x+y*y
            if pow(2, n-1, n) == 1:
                keep.append(y)
    return tuple(keep)


def _edges(case, x, a, z, b):
    """Every pair, even if the same two groups already had an edge."""
    ys, zs = _column(case, x), _column(case, z)
    delta = isqrt(case.k-(z-x)**2)
    for i, y in enumerate(ys):
        start = i+1 if x == z else bisect_left(zs, y-delta)
        for j in range(start, bisect_right(zs, y+delta)):
            yield a[i], b[j]


def _validate(case, row, ids, groups):
    """Check all visible sites, forced equivalences and group maxima.

    Additional equivalences can come from paths in the interior of a slice.
    """
    n = len(groups)
    require(n <= row["components"] <= row["vertices"], "group count")
    inner = case.inner**2 + case.k + isqrt(4*case.k*case.inner**2)
    outer = limit(case.k, case.outer)
    best = _rank(row["farthest"])
    maxima = set()
    for g, group in enumerate(groups):
        require(type(group) is list and len(group) == 3, "group payload")
        x, y, mark = group
        require(type(x) is type(y) is int and type(mark) is bool
                and row["x_begin"] <= x < row["x_end"] and x <= y
                and case.inner**2 <= x*x+y*y <= case.outer**2
                and (x, y) not in maxima, "group maximum")
        maxima.add((x, y))
        if x in ids:
            ys = _column(case, x)
            i = bisect_left(ys, y)
            require(i < len(ys) and ys[i] == y and ids[x][i] == g, "maximum label")
        else:
            require(_member(case, x, y), "maximum fails site test")
        require((_rank([x, y]) <= best if mark else x*x+y*y > inner)
                and (mark or [x, y] != row["farthest"]), "inconsistent inner mark")

    labels = sites = near = far = edges = 0
    for x, col in ids.items():
        ys = _column(case, x)
        require(len(col) == len(ys), "regenerated column length")
        sites += len(ys)
        for y, g in zip(ys, col):
            require(type(g) is int and 0 <= g < n and g <= labels, "noncanonical id")
            labels += g == labels
            rank = _rank((x, y))
            near += rank[0] <= inner
            far += rank[0] >= outer
            require((groups[g][2] or (rank[0] > inner and rank != best))
                    and _rank(groups[g][:2]) >= rank,
                    "group fails to cover a contact")
        for z in range(x, x+7):
            if z in ids:
                for a, b in _edges(case, x, col, z, ids[z]):
                    require(a == b, "split within-side edge")
                    edges += 1
    require(labels == n and sites <= row["vertices"] and edges <= row["edges"]
            and sites-n <= row["vertices"]-row["components"]
            and near <= row["inner_sites"] and far <= row["outer_sites"]
            and sum(g[2] for g in groups) <= row["inner_sites"], "contact census")


def _fields(case, row, side):
    first, end = _row(case, row)
    require(side in ("left", "right"), "invalid contact side")
    start = first if side == "left" else end-6
    positions = sha256()
    sites = 0
    for x in range(start, start+6):
        for y in _column(case, x):
            positions.update(pack("<II", x, y))
            sites += 1
    return dict(side=side, bounds=[first, end], sites=sites,
                positions_sha256=positions.hexdigest(), record_sha256=digest(original_bytes(row)))


def decode(receipt: bytes, case: Case, bounds: tuple[int, int], source: str, row: dict):
    """Check the common fields. The caller must check the exact trailer."""
    require(type(receipt) is bytes and 308 <= len(receipt) <= 64*1024**2, "receipt size")
    body = receipt[:-32]
    exact(digest(body), receipt[-32:].hex(), "receipt SHA-256")
    fingerprint(source)
    require(body[:72] == b"GMSEAM01"+source.encode(), "receipt format or source")
    first, end = _row(case, row)
    exact(bounds, (first, end), "receipt interval")
    exact(unpack_from("<6I", body, 72), (case.k, case.inner, case.outer, CUTOFF, first, end),
          "receipt geometry")
    stats = [row[k] for k in (*COUNTS[:6], "inner_sites", "outer_sites", "edges")]
    stats.extend((row["vertices"]-row["components"], row["mixed_moment_mod2_64"]))
    exact(unpack_from("<11Q", body, 96), stats, "receipt counts")
    exact([int.from_bytes(body[i:i+16], "little") for i in (184, 200)],
          [row["sum_x"], row["sum_y"]], "receipt sums")
    exact(unpack_from("<II", body, 216), row["farthest"] or [0, 0], "receipt maximum")
    roots, = unpack_from("<I", body, 224)
    cap = 2*(case.outer-case.inner)+2
    pos = 228+9*roots
    require(roots <= min(12*cap, row["components"]) and pos+48 <= len(body), "root count")
    groups = []
    for at in range(228, pos, 9):
        x, y, mark = unpack_from("<IIB", body, at)
        require(mark <= 1, "bad mark")
        groups.append([x, y, bool(mark)])

    def varint():
        nonlocal pos
        value = 0
        for shift in range(0, 35, 7):
            require(pos < len(body), "truncated varint")
            b = body[pos]
            pos += 1
            require(shift == 0 or b != 0, "nonminimal varint")
            value |= (b & 127) << shift
            if b < 128 and value < 2**32:
                return value
        raise ValueError("varint overflow")

    ids = {}
    for start in (first, end-6):
        for x in range(start, start+6):
            require(pos+4 <= len(body), "missing column")
            count, = unpack_from("<I", body, pos)
            pos += 4
            ys = _column(case, x)
            require(count == len(ys) <= cap, "wrong column length")
            prev, col = 0, []
            for y in ys:
                require(prev+varint() == y, "contact ordinate")
                prev = y
                col.append(varint())
            require(ids.setdefault(x, col) == col, "overlapping cuts")
    _validate(case, row, ids, groups)
    return ids, groups, body[pos:]


def packet(receipt: bytes, case: Case, bounds: tuple[int, int], source: str,
           side: str, row: dict) -> dict:
    """Read both GMSEAM01 tails, then project and relabel just one of them."""
    ids, groups, rest = decode(receipt, case, bounds, source, row)
    require(not rest, "trailing data")
    first, end = bounds
    projected = _fields(case, row, side)
    start = first if side == "left" else end-6
    rename = {}
    projected["ids"] = [[rename.setdefault(g, len(rename)) for g in ids[x]]
                        for x in range(start, start+6)]
    projected["groups"] = [groups[g] for g in rename]
    return projected


def _contact(case, row, packet, side):
    fields = _fields(case, row, side)
    require(type(packet) is dict and set(packet) == set(fields) | {"groups", "ids"},
            "packet fields")
    exact({k: packet[k] for k in fields}, fields, "packet identity")
    groups, ids = packet["groups"], packet["ids"]
    start = row["x_begin"] if side == "left" else row["x_end"]-6
    require(type(groups) is list and type(ids) is list and len(ids) == 6 and
            all(type(col) is list and len(col) == len(_column(case, x))
                for x, col in enumerate(ids, start)),
            "column shape")
    columns = dict(enumerate(ids, start))
    _validate(case, row, columns, groups)
    return columns, groups


def join(case: Case, left: dict, right: dict, left_packet: dict, right_packet: dict) -> dict:
    """Join the two contact partitions by graph traversal, including isolated groups."""
    a, lg = _contact(case, left, left_packet, "right")
    b, rg = _contact(case, right, right_packet, "left")
    require(left["x_end"] == right["x_begin"], "nonadjacent intervals")
    groups = lg+rg
    graph = [[] for _ in groups]
    edges = 0
    for x in a:
        for z in b:
            if z-x <= 6:
                for u, v in _edges(case, x, a[x], z, b[z]):
                    v += len(lg)
                    graph[u].append(v)
                    graph[v].append(u)
                    edges += 1
    seen = set()
    unions = 0
    reached = None
    for start in range(len(graph)):
        if start in seen:
            continue
        seen.add(start)
        queue = [start]
        for g in queue:
            for h in graph[g]:
                if h not in seen:
                    seen.add(h)
                    queue.append(h)
                    unions += 1
        if any(groups[g][2] for g in queue):
            far = max((groups[g][:2] for g in queue), key=_rank)
            reached = max(reached, far, key=_rank)
    best = max(left["farthest"], right["farthest"], reached, key=_rank)
    return dict(seam_edges=edges, seam_unions=unions, farthest=best,
                max_inner_connected_norm_sq=_rank(best)[0], max_reached_at_seam=reached,
                contact_sites=[left_packet["sites"], right_packet["sites"]],
                contact_groups=[len(lg), len(rg)])
