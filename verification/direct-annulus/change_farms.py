# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""How many times must the impala cross the boundary between pieces 47 and 48?"""
from __future__ import annotations

import argparse
from collections import Counter, defaultdict
from itertools import pairwise
import lzma
from pathlib import Path
import subprocess
import sys
import tarfile
import tempfile
import zlib

from cuts import ARCHIVE, CASE, norm, rank, read, unpack, width
from join40 import _column, packet
from records import EVIDENCE, HERE, SHARED, checksums, digest, exact, parse, require

STEP_FILE = "two-crossings.steps.gz"
RAW_HASH = "4d291b04f3504b8628d0d5e685a62be75e7c86e5c85f49e71d2afbcb1b1cca0e"
JUMPS = 170698
CUT = 453571247
START = (453571316, 724774495)
TIPS = [(453583638, 724835065), (453555833, 724903880), (453587839, 724926140)]
CHAIN = ["R1", "L276", "R1460"]
CROSSINGS = [(25789, (CUT+2, 724797114), (CUT-4, 724797112)),
             (132077, (CUT-3, 724883391), (CUT+2, 724883390))]


def fetch(folder, hashes, name, cap):
    data = read(folder/name, cap)
    exact(digest(data), hashes[name], name)
    return data


def decompress(data):
    stream = zlib.decompressobj(16+zlib.MAX_WBITS)
    steps = stream.decompress(data, JUMPS+1)
    require(stream.eof and not stream.unused_data and len(steps) == JUMPS,
            "expected a single gzip member containing exactly one byte per jump")
    return steps


def decode(steps):
    x, y = START
    path = [START]
    for i, byte in enumerate(steps, 1):
        a, b = divmod(byte, 13)
        dx, dy = a-6, b-6
        require(0 < dx*dx+dy*dy <= 40, f"illegal jump {i}")
        x += dx
        y += dy
        path.append((x, y))
    require(path[-1] == TIPS[-1], "wrong endpoint")
    return path


def coordinates(path):
    """Recover the original JSON, including the line breaks, for a bytewise replay."""
    body = ",\n".join('    {"a":%d,"b":%d}' % p for p in path)
    return ('{\n  "schema_version":1, "k_sq":40, "region":"full-octant",\n'
            '  "r_inner":855000001, "r_outer":855137326,\n'
            '  "source":"reverse40 independent prime corridor 512",\n'
            '  "path":[\n'+body+'\n  ]\n}\n').encode("ascii")


def prime_walk(raw, opt):
    """Test every landing using the independent coordinate checker."""
    with tempfile.TemporaryDirectory() as temp:
        path = Path(temp)/"walk.json"
        path.write_bytes(raw)
        cmd = [sys.executable, "-B", str(HERE.parent/"direct-walk"/"verify.py"),
               "--candidate", str(path), "--tip", *map(str, TIPS[-1]), "--sha256", RAW_HASH]
        if opt.replay:
            cmd += ["--replay", "--memory-mib", "1024"]
        if opt.span_checker:
            cmd += ["--span-checker", str(opt.span_checker)]
        subprocess.run(cmd, check=True)


def separate(a, b):
    """A local component touching both strips could bring marks from a third piece."""
    points = {tuple(g[:2]) for g in a["groups"]}
    require(points.isdisjoint(tuple(g[:2]) for g in b["groups"]),
            "component connects opposite strips of a piece")


def contacts(folder, hashes):
    manifest = parse(fetch(folder, hashes, "k40.manifest.json", 2**21))
    pieces = manifest["pieces"]
    require(manifest["schema"] == "direct-annulus-execution-v1" and
            manifest["case"] == "k40" and manifest["mode"] == "chunks"
            and len(pieces) == 64, "expected 64 K40 pieces")
    exact(manifest["record_sha256"], digest(fetch(folder, hashes, "k40.json", 8192)),
          "ordinary record")
    receipts = unpack(fetch(folder, hashes, ARCHIVE, 2**25), CASE, pieces)
    sites, groups = {}, {}
    for i, label in ((47, "L"), (48, "R")):
        bounds = CASE.interval(i, 64)
        left, right = (packet(receipts[i], CASE, bounds, SHARED, side, pieces[i]["record"])
                       for side in ("left", "right"))
        separate(left, right)
        face = right if i == 47 else left
        begin = bounds[1]-6 if i == 47 else bounds[0]
        groups.update((label+str(j), g) for j, g in enumerate(face["groups"]))
        for x, col in enumerate(face["ids"], begin):
            for y, j in zip(_column(CASE, x), col, strict=True):
                sites[x, y] = label+str(j)
    exact([CASE.interval(47, 64)[1], CASE.interval(48, 64)[0]], [CUT, CUT], "seam column")
    return sites, groups


def links(sites):
    """Count each undirected cross-cut jump once, including parallel group edges."""
    graph = defaultdict(Counter)
    for (x, y), g in sites.items():
        if x >= CUT:
            continue
        for z in range(CUT, x+7):
            for dy in range(-6, 7):
                if (z-x)**2+dy*dy <= 40 and (z, y+dy) in sites:
                    h = sites[z, y+dy]
                    graph[g][h] += 1
                    graph[h][g] += 1
    return graph


def layers(groups, graph):
    """A step in this graph costs one crossing. A walk inside a piece costs zero."""
    reached = {g for g, row in groups.items() if row[2]}
    wave = reached.copy()
    result = []
    while wave:
        best = max(reached, key=lambda g: rank(groups[g][:2]))
        result.append((len(reached), best))
        wave = {h for g in wave for h in graph[g]} - reached
        reached.update(wave)
    return result


def lower(sites, groups, graph):
    start, middle, end = CHAIN
    marked = {g for g, row in groups.items() if row[2]}
    exact(Counter(g[0] for g in groups), {"L": 9349, "R": 9573}, "group counts")
    exact(Counter(g[0] for g in marked), {"L": 7, "R": 1}, "initial marks")
    exact([groups[g][:2] for g in CHAIN], TIPS, "representatives")
    exact(sum(g == end for g in sites.values()), 475, "target contacts")
    exact(len(graph[end]), 64, "target neighbours")
    require(end not in marked and marked.isdisjoint(graph[end]),
            "target reached in fewer than two crossings")
    routes = [(g, h, end) for h in graph[end] for g in graph[h] if g in marked]
    exact(routes, [CHAIN], "unique two-crossing group chain")
    exact([graph[start][middle], graph[middle][end]], [107, 14], "edge multiplicities")
    exact(sum(sum(row.values()) for row in graph.values()), 2*52686, "all cut edges")
    rows = layers(groups, graph)
    exact([n for n, _ in rows], [8, 218, 604, 910, 1302, 1635, 1826, 1923, 1959, 1974, 1978],
          "number reached by crossing budget")
    exact([g for _, g in rows], CHAIN+[end]*8, "farthest reached groups")
    exact([width(p, CASE) for p in TIPS], [57891, 101478, 137325], "integer widths")
    return rows


def trace(path, sites):
    lo, hi = CASE.interval(47, 64)[0], CASE.interval(48, 64)[1]
    require(all(lo <= x < hi for x, _ in path), "walk left the two pieces")
    changes = [(i, a, b) for i, (a, b) in enumerate(pairwise(path), 1)
               if min(a[0], b[0]) < CUT <= max(a[0], b[0])]
    exact(changes, CROSSINGS, "crossing jumps")
    labels = [(sites[a], sites[b]) for _, a, b in changes]
    exact(labels, list(pairwise(CHAIN)), "itinerary")
    exact(sum(x < CUT for x, _ in path), 106288, "visits on the left")
    exact([min(path)[0], max(path)[0]], [453523628, 453598060], "horizontal extent")
    exact(sum(norm(a) > norm(b) for a, b in pairwise(path)), 69806, "inward jumps")
    full = sum((x-a)**2+(y-b)**2 == 40 for (x, y), (a, b) in pairwise(path))
    exact(full, 41116, "jumps of squared length 40")
    return changes


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--evidence", type=Path, default=EVIDENCE)
    parser.add_argument("--json", type=Path, help="write the verified coordinates to a new file")
    parser.add_argument("--span-checker", type=Path, help="also run span_cert_check")
    parser.add_argument("--replay", action="store_true", help="also rerun the C++ path search")
    opt = parser.parse_args()
    hashes = checksums(opt.evidence/"SHA256SUMS")
    path = decode(decompress(fetch(opt.evidence, hashes, STEP_FILE, 2**18)))
    raw = coordinates(path)
    prime_walk(raw, opt)
    sites, groups = contacts(opt.evidence, hashes)
    rows = lower(sites, groups, links(sites))
    print("Crossings allowed, groups reached, last group, point, integer width")
    for i, (n, g) in enumerate(rows):
        tip = groups[g][:2]
        print(i, n, g, tip, width(tip, CASE))
    for i, a, b in trace(path, sites):
        print("Jump", i, a, "to", b, sites[a], "to", sites[b])
    if opt.json:
        with opt.json.open("xb") as file:
            file.write(raw)
    print("PASS 170,698 prime jumps and 106,288 landings to the left of the cut.")
    print("The lower bound of two crossings depends on the two recorded interiors.")


if __name__ == "__main__":
    try:
        main()
    except (OSError, KeyError, TypeError, ValueError, zlib.error, tarfile.TarError,
            lzma.LZMAError, subprocess.CalledProcessError) as exc:
        sys.exit(f"check rejected: {exc}")
