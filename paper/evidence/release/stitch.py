# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Walk the saved W=15787 chain and check each port with the independent CPU tiles."""
import argparse
import gzip
from pathlib import Path
import sys

from verify import (CAPTURE, HERE, ROOT, START, check_attempt, checksum_text, digest, equal, file_name, parse, require,
                    run, subset, towers)

sys.path.insert(0, str(CAPTURE.parent))
from check_tile_capture import components, prime  # noqa: E402


def vertex(item, prefix=""):
    return item[prefix + "tile_index"], item[prefix + "group_label"]


def walk(trace):
    path = trace["stitch_path"]
    subset(trace, detected=True, event="bridge_lr", column_i=26202, reach_after=3)
    subset(path, enabled=True, reconstructed=True, final_bridge_present=True, recorded_edges=54719679,
           inner_path_edge_count=144, outer_path_edge_count=44)
    inside, outside, last = path["inner_path_edges"], path["outer_path_edges"], path["final_bridge"]
    equal([len(inside), len(outside)], [144, 44], "chain lengths")
    edges = [*inside, last, *reversed(outside)]
    nodes = [vertex(path["inner_source"])]
    for edge in edges:
        left, right = vertex(edge, "lhs_"), vertex(edge, "rhs_")
        require(nodes[-1] in (left, right), "broken stitch chain")
        nodes.append(right if nodes[-1] == left else left)
    equal(nodes[144], vertex(path["inner_endpoint"]), "inner endpoint of final bridge")
    equal(nodes[145], vertex(path["outer_endpoint"]), "outer endpoint of final bridge")
    equal(nodes[-1], vertex(path["outer_source"]), "outer source")
    require(len(set(nodes)) == len(nodes), "cycle in path")
    return nodes, edges


def coordinates(indices):
    """Invert the column-major flat indices with the integer octant sections."""
    roots = {}
    wanted = sorted(indices, reverse=True)
    offset = 0
    for i, (lo, hi) in enumerate(towers(80000000, 80015787)):
        limit = offset + hi - lo + 1
        while wanted and wanted[-1] < limit:
            t = wanted.pop()
            require(t >= offset, "invalid tile index")
            roots[t] = i, lo + t - offset
        if not wanted:
            return roots
        offset = limit
    raise ValueError("tile outside octant")


def check_ports(nodes, edges, sites, reports):
    # Recover the label translation separately on each visited tile.
    # An ordinal counts from 1, in the order of ports on just this face.
    labels = {}

    def port(edge, prefix):
        t, gpu = node = vertex(edge, prefix)
        face = "IOLR".index(edge[prefix + "face"])
        ordinal = edge[prefix + "ordinal"]
        report = reports[t]
        count = report[face]
        require(1 <= ordinal <= count, "port ordinal")
        cpu = report[4 + sum(report[:face]) + ordinal - 1]
        require(1 <= cpu <= 128 and 1 <= gpu <= 128, "group label")
        equal(labels.setdefault(node, (t, cpu)), (t, cpu), "port component")
        return count

    for edge in edges:
        i, j = sites[edge["lhs_tile_index"]]
        a, b = sites[edge["rhs_tile_index"]]
        kind = edge["event"], edge["lhs_face"], edge["rhs_face"], a-i, b-j
        require(kind in (("bridge_io", "O", "I", 0, 1), ("bridge_lr", "R", "L", 1, 0)),
                "faces of neighboring tiles")
        equal(edge["lhs_ordinal"], edge["rhs_ordinal"], "matched ordinals")
        equal(port(edge, "lhs_"), port(edge, "rhs_"), "matched face sizes")
    require(len(set(labels.values())) == len(nodes), "distinct labels collapsed")
    for node, start in [(nodes[0], 196), (nodes[-1], 212)]:
        tile, cpu = labels[node]
        index, bit = divmod(cpu-1, 8)
        require(reports[tile][start+index] & (1 << bit), "missing collar mark")


def detour(nodes, edges, sites):
    """A second calculation of the first two stitches, in GPU bitmap order."""
    equal([(sites[t], g) for t, g in nodes[:3]],
          [((26186, 311400), 7), ((26186, 311401), 3), ((26186, 311400), 17)], "first three groups")
    equal([e["lhs_ordinal"] for e in edges[:2]], [5, 14], "first two ports")
    x0, y0 = 26186*256, 311400*256

    def groups(y):
        points = [(a, b) for b in range(y-6, y+263) for a in range(x0-6, x0+263)
                  if 80000000**2 <= a*a+b*b <= 80015787**2 and prime(a*a+b*b)]
        roots, _, _ = components(points)
        visible = {r for (a, b), r in zip(points, roots) if
                   min(abs(a-x0), abs(a-x0-256), abs(b-y), abs(b-y-256)) <= 6
                   or a*a+b*b <= 80000006**2 or a*a+b*b >= 80015781**2}
        labels = {r: j for j, r in enumerate(sorted(visible), 1)}
        return {pt: labels.get(r, 0) for pt, r in zip(points, roots)}

    a, b = groups(y0), groups(y0+256)
    strip = sorted(a.keys() & b.keys(), key=lambda p: (p[1], p[0]))
    _, parts, _ = components(strip)
    reps = sorted(min(strip[j] for j in part) for part in parts)
    equal((len(strip), len(reps)), (133, 15), "shared strip")
    start, end = reps[4], reps[13]
    equal([start, end], [(6703724, 79718651), (6703874, 79718661)], "representatives")
    equal([a[start], b[start], b[end], a[end]], [7, 3, 3, 17], "two-stitch detour")
    equal([list(tile.values()).count(group) for tile, group in [(a, 7), (b, 3), (a, 17)]],
          [16, 389, 3], "local group sizes")
    # Shortest walk between the two representatives within B alone.
    queue, previous = [start], {start: None}
    for point in queue:
        if point == end:
            break
        x, y = point
        for dx in range(-6, 7):
            for dy in range(-6, 7):
                q = x+dx, y+dy
                if dx*dx+dy*dy <= 36 and b.get(q) == 3 and q not in previous:
                    previous[q] = point
                    queue.append(q)
    witness = [end]
    while witness[-1] != start:
        witness.append(previous[witness[-1]])
    equal([len(witness), max(y-y0-256 for _, y in witness)], [44, 28], "local detour")
    print("Shared strip, 133 primes and 15 ports. A7 → B3 → A17 via ports 5 and 14.")


def direct_walk():
    raw = (ROOT / "verification/direct-walk/calibration.json").read_bytes()
    equal(digest(raw), "08ecb2b990cc7c7408551443f626460a0b554343b8b79e385c44bd14605b8679",
          "direct coordinate file")
    doc = parse(raw)
    subset(doc, schema_version=1, k_sq=36, region="full-octant", r_inner=80000000, r_outer=80015787)
    return [(p["a"], p["b"]) for p in doc["path"]]


def compare_walks(longer, shorter, sites):
    """Rectangle membership, independent of the C++ prime enumeration."""
    equal((len(longer), len(shorter)), (10333, 9093), "walk lengths")
    for points in (longer, shorter):
        require(len(set(points)) == len(points), "walk repeats a point")
    boxes = [(256*i-6, 256*i+262, 256*j-6, 256*j+262) for i, j in sites.values()]

    def inside(p):
        a, b = p
        return any(x <= a <= xx and y <= b <= yy for x, xx, y, yy in boxes)

    require(all(map(inside, longer)), "point outside reconstructed tiles")
    flags = "".join("1" if inside(p) else "0" for p in shorter)
    # Position 1 is the first point, both ends of each interval included.
    spans = []
    for n, flag in enumerate(flags, 1):
        if flag == "0":
            if spans and spans[-1][1] == n-1:
                spans[-1][1] = n
            else:
                spans.append([n, n])
    equal(spans, [[1, 66], [1648, 1715], [2759, 2820], [4512, 4890], [7519, 7561]], "outside intervals")
    equal(flags.count("0"), 618, "sites outside")
    equal([shorter[0], shorter[66]], [(6703509, 79718654), (6703610, 79718757)], "first outside and inside")
    a, b = shorter[0]
    d2 = min(max(x-a, 0, a-xx)**2 + max(y-b, 0, b-yy)**2 for x, xx, y, yy in boxes)
    equal(d2, 101**2, "distance to the nearest halo")
    require(inside((a+101, b)) and 80000000**2 <= (a+101)**2+b*b <= 80015787**2,
            "nearest halo point inside the annulus")
    common = set(longer) & set(shorter)
    shared = len(common)
    suffix = 0
    for p, q in zip(reversed(longer), reversed(shorter)):
        if p != q:
            break
        suffix += 1
    equal((shared, suffix, longer[-suffix]), (7638, 221, (6706967, 79733672)), "shared sites and final segment")
    order = [p for p in longer if p in common]
    equal(order, [p for p in shorter if p in common], "order of common sites")
    # Partition at common sites. The first interval starts separately on
    # each path, all later pairs of intervals have the same two endpoints.
    left, right = ({p: i for i, p in enumerate(path)} for path in (longer, shorter))
    i0 = j0 = 0
    savings = []
    for p in order:
        i, j = left[p], right[p]
        if i-i0 != j-j0:
            savings.append((i-i0, j-j0, flags[j0:j+1].count("0")))
            cut = i0, j0, i, j
        i0, j0 = i, j
    equal(savings, [(196, 146, 66), (280, 153, 68), (178, 174, 62), (1028, 545, 379), (753, 177, 43)],
          "intervals with different jump counts")
    i0, j0, i, j = cut
    equal((longer[i0], longer[i]), ((6707576, 79730841), (6707227, 79731368)), "last shortcut endpoints")
    outside = [shorter[n] for n in range(j0, j+1) if flags[n] == "0"]
    require((26201, 311449) not in sites.values() and
            all(0 < x-26201*256 < 256 and 0 < y-311449*256 < 256 for x, y in outside),
            "one extra tile must contain all 43 missing sites of the last interval")
    splice = longer[:i0] + shorter[j0:j+1] + longer[i+1:]
    equal((len(splice), len(set(splice))), (9757, 9757), "spliced walk")
    print(f"The 9,093-point walk has 618 sites outside the union, starting at {shorter[0]}.")
    print(f"Point 67 at {shorter[66]} is the first inside. The two paths share {shared:,} sites.")
    print(f"The last {suffix} points agree from {longer[-suffix]} through {longer[-1]}.")
    return flags, splice


def verify_stitch(folder, checker):
    require((folder / "SHA256SUMS").read_bytes() == checksum_text(folder).encode(), "measurements checksum")
    attempt = parse((folder / "records.json").read_bytes())[START]
    check_attempt(START, attempt)
    row = attempt["rows"][-1]
    nodes, edges = walk(row["spanning_trace"])
    order = list(dict.fromkeys(t for t, _ in nodes))
    equal(len(order), 157, "worked tile count")
    sites = coordinates(order)
    detour(nodes, edges, sites)
    direct = direct_walk()
    request = "".join(f"{x} {y}\n" for x, y in [*(sites[t] for t in order), *direct])
    lines = run([checker], request).splitlines()
    reports = {t: bytes(map(int, s.split())) for t, s in zip(order, lines[:len(order)], strict=True)}
    require(all(len(r) == 228 for r in reports.values()), "incomplete CPU report")
    check_ports(nodes, edges, sites, reports)
    count, inner, outer, length = map(int, lines[len(order)].split())
    equal((count, inner, outer, length), (369688, 103, 48, 10333), "distinct prime counts and path length")
    print(f"189 matched stitches on 157 regenerated tiles, {count:,} distinct primes, "
          f"{inner:,} inner and {outer:,} outer marks.")
    key = row["original_sha256"]["span-cert.json"]
    raw = gzip.decompress((folder / file_name(key, "path")).read_bytes())
    equal(digest(raw), key, "coordinate file")
    expected = [(p["a"], p["b"]) for p in parse(raw)["path"]]
    require(not {(6703724, 79718651), (6703874, 79718661)}.intersection(expected),
            "the final search bypasses the two representative primes")
    end = len(order) + 1 + length
    points = [tuple(map(int, s.split())) for s in lines[len(order)+1:end]]
    equal(points, expected, "breadth-first path in the union of the 157 tile halos")
    print(f"Reconstructed all {len(points):,} coordinates in order.")
    flags, splice = compare_walks(points, direct, sites)
    equal(lines[end], flags, "prime and rectangle membership at every point")
    equal(list(map(int, lines[end+1].split())), [371984, 103, 48, 9757], "expanded prime counts and path length")
    expanded = [tuple(map(int, s.split())) for s in lines[end+2:]]
    equal((len(expanded), expanded[0], expanded[-1]), (len(splice), points[0], points[-1]),
          "shortest path endpoints after adding one tile")
    equal(len(set(expanded) & set(splice)), 9719, "two equal-length routes in the expanded union")
    print("Adding tile (26201, 311449) gives 371,984 primes. The minimum drops from 10,332 to 9,756 jumps.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--folder", type=Path, default=HERE / "measurements")
    parser.add_argument("--checker", type=Path, required=True, help="compiled stitch_tiles.cpp")
    args = parser.parse_args()
    verify_stitch(args.folder, args.checker)
