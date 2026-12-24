# /// script
# requires-python = ">=3.9"
# dependencies = []
# ///
"""Reconstruct the unretired frontier from archived reports, independently of CUDA.

Only consume a prefix when every report in it occurs in the sample. Rebuild
the graph of tile-qualified labels and search it from scratch after each
column. Use column.cpp to check the first calibration frontier from the primes.
"""

import argparse
from collections import defaultdict
from hashlib import sha256
from math import isqrt
from pathlib import Path
import gzip
import json


def require(ok, msg):
    if not ok:
        raise ValueError(msg)


def bounds(r, R, i):
    """Enumerate just the 257 vertical sections of this closed tower."""
    low, high = R + 1, -1
    for x in range(i * 256, (i + 1) * 256 + 1):
        if 2 * x * x > R * R:
            break
        lo = max(x, isqrt(r * r - x * x - 1) + 1 if x < r else 0)
        hi = isqrt(R * R - x * x)
        if lo <= hi:
            low, high = min(low, lo), max(high, hi)
    require(low <= high, "empty column")
    return range(max(0, (low - 1) // 256), high // 256 + 1)


def reports(file, digest=None):
    raw = gzip.decompress(file.read_bytes())
    if digest is not None:
        require(sha256(raw).hexdigest() == digest, "sample digest")
    data = {}
    geom = set()
    for line in raw.splitlines():
        row = json.loads(line)
        geom.add((row["k_sq"], row["r_inner"], row["r_outer"]))
        addr = row["tile"]["i"], row["tile"]["j"]
        require(addr not in data, "duplicate")
        require(
            (addr[0] * 256, addr[1] * 256) == (row["tile"]["a_lo"], row["tile"]["b_lo"]), "coordinates"
        )
        op = row["tileop"]
        require(row["region"] == "full-octant", "wrong region")
        for field, length in (("inner_flags", 16), ("outer_flags", 16), ("n", 4), ("face_groups", 192)):
            buf = op[field]
            require(
                isinstance(buf, list)
                and len(buf) == length
                and all(type(x) is int and 0 <= x < 256 for x in buf),
                "byte field",
            )
        groups = op["face_groups"]

        require(type(op["tile_flags"]) is int and op["tile_flags"] in (0, 2), "status")
        pos = 0
        faces = []
        for count in op["n"]:
            require(type(count) is int and 0 <= count <= 192 - pos, "port counts")
            labels = groups[pos : pos + count]
            require(all(type(g) is int and 1 <= g <= 128 for g in labels), "labels")
            faces.append([(addr, g) for g in labels])
            pos += count
        require(not any(groups[pos:]), "padding")
        require(not pos or not op["tile_flags"], "invalid tile")
        masks = [int.from_bytes(bytes(op[f]), "little") for f in ("inner_flags", "outer_flags")]
        marks = {
            (addr, g): sum(((m >> (g - 1)) & 1) << d for d, m in enumerate(masks)) for g in groups[:pos]
        }
        require(not op["tile_flags"] or not any(masks), "empty marked tile")
        data[addr] = faces, marks
    ((K, r, R),) = geom
    return K, r, R, data


def components(graph, marks, ports):
    """Search all connected components in the prefix, including retired ones."""
    labels = {}
    flags = []
    for p in graph:
        if p in labels:
            continue
        queue = [p]
        labels[p] = len(flags)
        mask = 0
        for a in queue:
            mask |= marks[a]
            for b in graph[a]:
                if b not in labels:
                    labels[b] = labels[a]
                    queue.append(b)
        flags.append(mask)
    # Compaction keeps only classes with a right port. A crossing
    # anywhere in the prefix remains true, even in a retired class.
    active = {labels[p] for _, _, p in ports}
    hist = tuple(sum(flags[g] == m for g in active) for m in range(4))
    canonical = {}
    rows = []
    for j, ordinal, v in ports:
        label = labels[v]
        k = canonical.setdefault(label, len(canonical) + 1)
        rows.append(f"{j},{ordinal},{k},{flags[label]}\n")
    encoded = "".join(rows).encode("ascii")
    return (
        len(graph),
        len(flags),
        len(ports),
        len({p for _, _, p in ports}),
        len(active),
        hist,
        encoded,
        3 in flags,
    )


def prefix(K, r, R, data):
    graph = defaultdict(set)
    marks = {}
    C = isqrt(K)
    d = isqrt(K // 2)
    H = isqrt(2 * (R - r) ** 2)
    live_cap = ((2 * C + 1 + d) // (d + 1)) * (1 + (H + d) // (d + 1))

    def join(left, right):
        require(len(left) == len(right), "port count mismatch")
        for p, q in zip(left, right):
            graph[p].add(q)
            graph[q].add(p)

    for i in range(1 + isqrt(R * R // 2) // 256):
        js = bounds(r, R, i)
        if not all((i, j) in data for j in js):
            break
        require(len(js) == sum(1 for x, j in data if x == i), "row identity")
        ports = []
        for j in js:
            faces, local = data[i, j]
            for v, m in local.items():
                graph[v] = set()
                marks[v] = m
            # Bottom/top, then left/right, in the order specified by the reports.
            if (i, j - 1) in data:
                join(data[i, j - 1][0][1], faces[0])
            if (i - 1, j) in data:
                join(data[i - 1, j][0][3], faces[2])
            ports.extend((j, k, p) for k, p in enumerate(faces[3], 1))
        counts = components(graph, marks, ports)
        require(len(js) <= H // 256 + 3 and counts[2] <= 192 * len(js), "geometry")
        require(counts[4] <= min(counts[3], 128 * len(js), live_cap), "frontier")
        yield (i, len(js), *counts)


def main(root, direct):
    grids(root)
    saved = {}
    terminal = []
    for phase in ("release", "source32"):
        folder = root / phase / "measurements"
        manifest = json.loads((folder / "records.json").read_bytes())
        sections = manifest.values() if phase == "release" else [{"rows": manifest}]
        for item in sections:
            for row in item["rows"]:
                cfg = row["measurement"]
                digest = row["original_sha256"]["samples.tiles.jsonl"]
                sample = folder / (digest + ".samples.gz")
                if phase == "source32" and not sample.is_file():
                    sample = root / "release" / "measurements" / sample.name
                K, r, R, data = reports(sample, digest)
                g = cfg["radii"]
                require((K, r, R) == (g["k_sq"], g["r_inner"], g["r_outer"]), "geometry")
                t = cfg["tiles"]
                X = isqrt(R * R // 2)
                gap = (X // 256 + 1) * 256 - X
                cc = cfg["stats_v2"]["component_census"]
                require(
                    t["columns_ingested"] == 1 + X // 256
                    and t["active"] == t["ingested"] == t["produced"],
                    "completion",
                )
                require(gap > isqrt(K), "right strip touches domain")
                require(cc["initialized"] and cc["live_frontier_only"], "final snapshot")
                require(cc["total_components"] == cc["live_group_nodes"] == 0, "terminal census")
                require((cfg["verdict"] == "SPANNING") == cc["spanning_detected"], "latch")
                terminal.append((gap, cc["spanning_detected"]))
                seq = list(prefix(K, r, R, data))
                if not seq:
                    continue
                case = K, r, R
                require(seq == saved.setdefault(case, seq), "reruns disagree")
                if len(data) == t["active"]:
                    require(len(seq) == t["columns_ingested"], "full replay")
                    require(seq[-1][-1] == cc["spanning_detected"] and seq[-1][6] == 0, "final replay")
    for w in (15782, 15790):
        geom = reports(root / "samples" / f"k36-r80000000-w{w}.jsonl.gz")
        key = geom[:3]
        require(list(prefix(*geom)) == saved[key], "earlier axis differs")
    for R, total, peak in [(478, 4, 1), (768, 9, 1), (2048, 37, 4), (8192, 451, 30)]:
        seq = saved[32, 101, R]
        require(sum(t[1] for t in seq) == total, "control coverage")
        require(max(t[6] for t in seq) == peak, "control peak")
        print(f"K=32, r=101, R={R}. All {total} tiles. Peak live count {peak}.")
        print("Classes after each column", *[t[6] for t in seq])
        if R == 8192:
            require(seq[7][4:7] == (177, 62, 30) and seq[-1][2:4] == (1721, 74), "example")
    require(
        (len(terminal), sum(s for _, s in terminal), min(x for x, _ in terminal)) == (25, 8, 83),
        "December census totals",
    )
    print(
        f"{len(terminal)} final censuses. All empty. "
        f"{sum(s for _, s in terminal)} positive. Minimum gap to final right face {min(x for x, _ in terminal)}."
    )
    # Compare actual ordered rows, not just a checksum or a count.
    encodings = []
    for w in (15782, 15790):
        (first,) = saved[36, 80000000, 80000000 + w]
        require(
            first[0:2] == (0, 63) and first[4:8] == (1175, 847, 714, (710, 2, 2, 0)) and not first[-1],
            "first frontier",
        )
        encodings.append(first[-2])
    require(len(set(encodings)) == 1, "first frontiers differ")
    print("At r=80000000 the two first frontiers agree, including their marks.")
    print("1175 entries, 847 tile-qualified groups, 714 classes (710 neutral, two inner, two outer).")
    print("SHA256 of one list", sha256(encodings[0]).hexdigest())
    if direct is not None:
        expected = b"".join(
            f"{w},".encode("ascii") + line
            for w, buf in zip((15782, 15790), encodings)
            for line in buf.splitlines(keepends=True)
        )
        require(direct.read_bytes() == expected, "direct search differs from reported frontier")
        print("The direct search matches all 2350 entries.")


def grids(root):
    """Count towers by the integer sections of Lemma 2 in §4.4."""
    cases = [
        (80000000, 15782, 15444897, 90, 3),
        (80000000, 15790, 15452696, 90, 14),
        (72739560, 32768, 28855587, 183, 499),
        (855000001, 262144, 2689814835, 1450, 613),
    ]
    history = json.loads((root / "records.json").read_bytes())
    for r, W, expected, maximum, ties in cases:
        R = r + W
        last = isqrt(R * R // 2)
        turn = isqrt((r * r - 1) // 2) + 1
        bound = isqrt(2 * W * W) // 256 + 3
        tiles = highest = examples = 0
        # The lower envelope decreases to the diagonal and rises beyond it.
        # The upper envelope decreases throughout the octant.
        for x in range(0, last + 1, 256):
            z = min(x + 256, last)
            lo = isqrt(r * r - z * z - 1) + 1 if z < turn else max(x, turn)
            hi = isqrt(R * R - x * x)
            h = hi // 256 - max(0, (lo - 1) // 256) + 1
            require(0 < h <= bound, "tower height")
            tiles += h
            if h > highest:
                highest, examples, first = h, 1, x // 256
            elif h == highest:
                examples += 1
        require((tiles, highest, examples) == (expected, maximum, ties), "grid")
        require(len(bounds(r, R, first)) == highest, "maximum example")
        counts = {
            a["tiles"]["active"]
            for a in history
            if a["radii"]["r_inner"] == r and a["radii"]["r_outer"] == R
        }
        require(counts == {tiles}, "historical grid")
        print(
            f"r={r}, W={W}, {tiles} tiles. Tallest tower {highest}, bound {bound}. "
            f"First at column {first}, {examples} at this height."
        )


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--evidence", type=Path, default=Path(__file__).resolve().parent.parent)
    cli.add_argument("--direct", type=Path, help="CSV output of column.cpp")
    args = cli.parse_args()
    main(args.evidence, args.direct)
