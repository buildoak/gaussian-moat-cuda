#!/usr/bin/env python3
# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Recover the illustration and two example jumps from Zenodo 24600452."""

import argparse
import hashlib
import json
import math
import re
import struct
import subprocess
import sys
import zipfile
from pathlib import Path

from check import CLAIMS, LARGE, SMALL, authenticate, plan, require

HERE = Path(__file__).resolve().parent


def frames(path, k):
    plan(path, k)  # validate the official index before parsing parts
    folder = f"moat_curve/r{k}/"
    with zipfile.ZipFile(path) as z:
        info = json.loads(z.read(folder + "chain_parts.json"))
        for j, part in enumerate(info["parts"], 1):
            data = z.read(folder + part["path"])
            require(hashlib.sha256(data).hexdigest() == part["sha256"], "part digest")
            require(data[:8] == b"MCFZ\1\0\0\0", "frame header")
            i = 8
            count = 0
            while i < len(data):
                n, size = struct.unpack_from("<QQ", data, i)
                i += 16
                require(0 < n <= 4194304 and 0 < size <= len(data) - i, "frame size")
                moves = subprocess.run(
                    ["zstd", "--decompress", "--stdout", "--quiet"],
                    input=data[i : i + size],
                    stdout=subprocess.PIPE,
                    check=True,
                ).stdout
                require(len(moves) == n, "decoded frame length")
                yield moves
                count += n
                i += size
            require(count == part["moves"], "part length")
            if k == 40:
                print(f"K=40 checked part {j}/{len(info['parts'])}", file=sys.stderr)


def trace(path, k, rows, beyond=None):
    """Recover all vertical sides in rows, and all sides right of the cap."""
    prefix = f"moat_curve/r{k}/"
    with zipfile.ZipFile(path) as z:
        info = json.loads(z.read(prefix + "chain_parts.json"))
    x, y = info["start"]
    visible = {b: [] for b in rows}
    high = {}
    for moves in frames(path, k):
        # The counts give a box containing every corner of this chunk.
        # Even a skipped chunk advances the cursor by its exact displacement.
        for i in range(0, len(moves), 4096):
            block = moves[i : i + 4096]
            right, up, left, down = [block.count(t) for t in range(4)]
            require(right + up + left + down == len(block), "invalid move")
            touches = bool(rows) and y + up >= rows.start and y - down <= rows.stop - 1
            may_exceed = (
                beyond is not None and (x + right) ** 2 + (y + up) ** 2 > beyond
            )
            if not (touches or may_exceed):
                x += right - left
                y += up - down
                continue
            for t in block:
                if t == 0:
                    x += 1
                elif t == 2:
                    x -= 1
                else:
                    b = y + (t == 1)
                    if b in visible:
                        visible[b].append(x)
                    if beyond is not None and 0 <= b <= x and x * x + b * b > beyond:
                        high.setdefault(b, []).append(x)
                    y += 1 if t == 1 else -1
    require([x, y] == info["end"], "wrong end")
    return {b: sorted(a) for b, a in visible.items()}, high


def odd(cuts, x):
    return sum(i >= x for i in cuts) % 2 == 1


def past_cap(high, k):
    """Beyond P only sides to the right of the disk can affect parity."""
    c = CLAIMS[str(k)]
    cells = []
    for b, cuts in sorted(high.items()):
        lo = max(b, math.isqrt(max(0, c["norm"] - b * b)) + 1)
        hi = min(max(cuts), math.isqrt(max(0, c["n_hi"] - 1 - b * b)))
        for x in range(lo, hi + 1):
            if odd(cuts, x):
                n = x * x + b * b
                d = next(i for i in range(2, math.isqrt(n) + 1) if n % i == 0)
                require(b > 0 and 1 < d < n, "need an off-axis composite")
                cells.append(dict(x=x, row=b, norm=n, divisor=d))
    require(len(cells) == c["cells_past_P"], "unexpected tail")
    return cells


def detail(path):
    authenticate(path)
    a, _ = trace(path, 26, range(270455, 270466))
    c = CLAIMS["26"]
    inside = []
    for b, cuts in a.items():
        require(len(cuts) >= 2 and cuts[-2] < cuts[-1], "last interval")
        first = cuts[-2] + 1
        # Check the entire crop, including the rows whose last interval
        # starts beyond the figure's right edge.
        for x in range(968422, max(first, 968440) + 1):
            require(c["n_lo"] <= x * x + b * b < c["n_hi"], "crop outside norm band")
            require(odd(cuts, x) == (x >= first), "another interval in the crop")
        inside.append(first)
    b, high = trace(path, 36, range(11909900, 11909901), CLAIMS["36"]["norm"])
    return dict(
        figure_first_row=270455,
        figure_first_inside=inside,
        sides_26={"270458": a[270458], "270461": a[270461]},
        sides_36={"11909900": b[11909900]},
        past_36=past_cap(high, 36)[0],
    )


def match_sources(result, root):
    drawing = (root / "paper/figures/build-escape.mjs").read_text()
    lean = (root / "formal/TileOp/ApparentExit.lean").read_text()

    def values(pattern, source):
        m = re.search(pattern + r"\[([0-9,\s]+)\]", source)
        require(m, "missing source list")
        return [int(n) for n in m.group(1).split(",")]

    require(
        values(r"const inside\s*=\s*", drawing) == result["figure_first_inside"],
        "drawing",
    )
    for name, b in [("X", "270458"), ("Y", "270461")]:
        require(
            values(f"def row{name} : List Int := ", lean) == result["sides_26"][b],
            "Lean K26",
        )
    require(values(r"oddSides\s+", lean) == result["sides_36"]["11909900"], "Lean K36")


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("directory", type=Path)
    mode = p.add_mutually_exclusive_group()
    mode.add_argument(
        "--k40-tail",
        action="store_true",
        help="use only the K40 archive to recover the three cells beyond the cap",
    )
    mode.add_argument(
        "--sources",
        type=Path,
        help="compare against this checkout's figure and Lean sources",
    )
    a = p.parse_args()
    if a.k40_tail:
        path = a.directory / LARGE
        authenticate(path)
        _, high = trace(path, 40, range(0), CLAIMS["40"]["norm"])
        result = {"past_40": past_cap(high, 40)}
    else:
        result = detail(a.directory / SMALL)
        if a.sources:
            match_sources(result, a.sources)
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()
