"""Recheck the cuts of the long six-unit experiment. Invoke via wide36.py."""
from __future__ import annotations

import argparse
import json
import os
import re
from math import isqrt
from struct import iter_unpack, unpack_from
import subprocess
from pathlib import Path
import tempfile

from cuts import bundle, norm, read, unpack, rank, MIB
from join40 import _column, _edges, _member, decode
from receipts import verify_execution
from records import (CASES, HERE, MAXIMUM, SHARED, build, checksums, compile_one, digest,
                     exact, limit, parse, require)


def order(p):
    return norm(p), *p


def earlier(first, second):
    if not first or not second:
        return first or second
    return min(first, second, key=order)


def minimum(case, row, ids, groups, trailer):
    """Each group has a lowest point. Its highest tells us if it meets the rim."""
    require(trailer[:8] == b"GMINLET1" and len(trailer) == 16+8*len(groups), "inlet trailer")
    local = unpack_from("<II", trailer, 8)
    inner = case.inner**2 + case.k + isqrt(4*case.k*case.inner**2)
    outer = limit(case.k, case.outer)

    def valid(x, y):
        return (row["x_begin"] <= x < row["x_end"] and x <= y and
                case.inner**2 <= x*x+y*y <= case.outer**2 and _member(case, x, y))

    if row["outer_sites"]:
        require(valid(*local), "bad nearest point")
    else:
        exact(local, (0, 0), "no exterior sites")
        local = None
    exact(bool(local) and norm(local) <= inner, row[MAXIMUM] >= outer, "local verdicts")
    lows = list(iter_unpack("<II", trailer[16:]))
    require(len(set(lows)) == len(lows), "duplicate low point")
    claims = {}
    for i, (point, high) in enumerate(zip(lows, groups, strict=True)):
        x, y, mark = high
        require(valid(*point), "retained site required")
        require(order(point) <= order((x, y)) and rank(point) <= rank((x, y)),
                "reversed or inconsistent extrema")
        exact(norm(point) <= inner, mark, "low point vs inner mark")
        if x*x+y*y >= outer:
            require(local and order(local) <= order(point), "local minimum too high")
        if point[0] in ids:
            claims[point] = i
    for x, col in ids.items():
        for y, i in zip(_column(case, x), col, strict=True):
            require(order(lows[i]) <= order((x, y)), "contact below its component")
            if (x, y) in claims:
                exact(claims.pop((x, y)), i, "low point label")
    require(not claims, "missing contact at a group minimum")
    return local, lows


def reconnect(case, rows, seams, source, verbose=False):
    """One vertex for each group touching either strip, two objectives.

    The same labels are used at both ends of a piece. Interior-only
    components have already contributed to its two recorded extrema.
    """
    require(len(rows) == len(seams) >= 2, "need every piece")
    pending = {}
    graph = []
    highs, lows = [], []
    edges = shared = 0
    deepest = None
    outer = limit(case.k, case.outer)
    for index, (row, raw) in enumerate(zip(rows, seams, strict=True)):
        first, end = case.interval(index, len(rows))
        ids, groups, trailer = decode(raw, case, (first, end), source, row)
        local, bottom = minimum(case, row, ids, groups, trailer)
        deepest = earlier(deepest, local)
        offset = len(graph)
        graph.extend([] for _ in groups)
        highs.extend(groups)
        lows.extend(bottom)

        def strip(start):
            return {x: [i+offset for i in ids[x]] for x in range(start, start+6)}

        left, right = strip(first), strip(end-6)
        shared += len({v for col in left.values() for v in col} &
                      {v for col in right.values() for v in col})
        for x, old in pending.items():
            for z, new in left.items():
                if z-x > 6:
                    continue
                for u, v in _edges(case, x, old, z, new):
                    graph[u].append(v)
                    graph[v].append(u)
                    edges += 1
        pending = right
        if verbose:
            print("Piece", index, "  groups", len(groups), "  cumulative edges", edges,
                  "  nearest", local, flush=True)

    best = max((row["farthest"] for row in rows), key=rank)
    seen = bytearray(len(highs))
    links = 0
    for i in range(len(highs)):
        if seen[i]:
            continue
        queue = [i]
        seen[i] = 1
        for u in queue:
            for v in graph[u]:
                if not seen[v]:
                    queue.append(v)
                    seen[v] = 1
                    links += 1
        high = max((highs[j][:2] for j in queue), key=rank)
        if any(highs[j][2] for j in queue):
            best = max(best, high, key=rank)
        if norm(high) >= outer:
            deepest = earlier(deepest, min((lows[j] for j in queue), key=order))
    return {"seam_edges": edges, "seam_unions": links, "both_strips": shared,
            "farthest": list(best) if best else None, MAXIMUM: rank(best)[0],
            "nearest": list(deepest) if deepest else None, "min_outer_connected_norm_sq": norm(deepest)}


def native(binary, case, receipts, record, folder):
    args = [str(binary), *case.args()]
    for i, receipt in enumerate(receipts):
        path = folder/f"{i:03d}.seam"
        with path.open("xb") as out:
            out.write(receipt)
        args.extend(["--merge", str(path)])
    proc = subprocess.run(args, check=True, capture_output=True,
                          env=os.environ | {"MOAT_SHOW_MINIMUM": "1"})
    require(proc.stdout == record, "native merge changed the record")
    lines = proc.stderr.splitlines()
    require(len(lines) == 2 and re.fullmatch(rb"inlet [0-9]+ [0-9]+ [0-9]+", lines[1]),
            "native minimum")
    x, y, n = map(int, lines[1].split()[1:])
    exact(n, x*x+y*y, "minimum norm")
    return [x, y] if n else None


def endpoints(raw, data, low):
    """The original JSON records the outward maximum. Keep that format intact.

    Tie the result of the reverse join to the exact same pieces and record.
    No primality inference is made for a retained vertex in either direction.
    """
    result = parse(raw)
    exact(norm(result["farthest"]), result[MAXIMUM], "forward norm")
    return {
        "schema": "direct36-two-directions-v1",
        "record_sha256": digest(raw),
        "archive_sha256": digest(data),
        "k_sq": result["k_sq"],
        "inner": result["inner"],
        "outer": result["outer"],
        "farthest": result["farthest"],
        MAXIMUM: result[MAXIMUM],
        "nearest": low,
        "min_outer_connected_norm_sq": norm(low),
    }


def replay(opt, folder):
    name = "wide36"
    case = CASES[name]
    archive = opt.evidence / (name + "-cuts.tar.xz")
    raw = read(opt.evidence / (name + ".json"), MIB)
    index = read(opt.evidence / (name + ".manifest.json"), 2*MIB)
    result, manifest = map(parse, (raw, index))
    require(manifest["mode"] == "chunks", "need the cut records")
    pieces = manifest["pieces"]
    exact(len(pieces), opt.count, "number of pieces")
    geo = compile_one(HERE / "geometry.cpp", folder / "geometry")
    verify_execution(name, case, raw, manifest, geo)
    data = bundle(opt.pack, opt.count) if opt.pack else read(archive, 64*MIB)
    if opt.published:
        require(not opt.pack, "refusing to overwrite a published collection")
        hashes = checksums(opt.evidence / "SHA256SUMS")
        for f, blob in ((name+".json", raw), (name+".manifest.json", index), (archive.name, data)):
            exact(digest(blob), hashes[f], f)
    receipts = unpack(data, case, pieces)
    print("Receipts and logs", len(receipts), "  archive SHA-256", digest(data), flush=True)
    low = native(build(folder, case.k), case, receipts, raw, folder)
    both = endpoints(raw, data, low)
    side = opt.evidence / (name + ".ends.json")
    if opt.published or (not opt.pack and side.exists()):
        saved = read(side, MIB)
        if opt.published:
            exact(digest(saved), hashes[side.name], side.name)
        exact(parse(saved), both, "results in both directions")
    print("C++ merge agrees byte for byte", result["result"], result["farthest"], result[MAXIMUM])
    print("Nearest point connected to the outer collar", low, "  squared norm", norm(low))
    if opt.python:
        replayed = reconnect(case, [p["record"] for p in pieces], receipts, SHARED, True)
        for key in ("seam_edges", "seam_unions"):
            exact(replayed[key], manifest[key], key)
        for key in ("farthest", MAXIMUM):
            exact(replayed[key], result[key], key)
        exact(replayed["nearest"], low, "reverse direction")
        print("Independent join agrees", replayed)
    if opt.pack:
        require(not side.exists(), "use a new evidence directory")
        with archive.open("xb") as f:
            f.write(data)
        with side.open("x") as f:
            f.write(json.dumps(both, indent=2) + "\n")
    if result[MAXIMUM] < limit(case.k, case.outer):
        print("Upper bound on squared norm subject to the interior searches", result[MAXIMUM])
    else:
        print("A candidate gets across. The question about the origin remains open here.")
    if low and norm(low) > (case.inner+6)**2:
        print("Lower bound on squared norm from the rim, with the same proviso", norm(low))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("count", type=int)
    parser.add_argument("evidence", type=Path)
    parser.add_argument("--published", action="store_true")
    parser.add_argument("--python", action="store_true")
    parser.add_argument("--pack", type=Path)
    args = parser.parse_args()
    if "wide36" not in CASES:
        parser.error("run wide36.py to bind this replay to the wide source")
    with tempfile.TemporaryDirectory() as tmp:
        replay(args, Path(tmp))
