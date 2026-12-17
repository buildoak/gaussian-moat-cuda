"""Rebuild the table in §6.17 from the two sets of receipts.

This is a consistency check. For the computations on Tinsman's actual
archives see verification/compare-paths/ and verification/compare-curves/.
"""
from __future__ import annotations

from math import atan2, degrees, hypot, isqrt
import json
from pathlib import Path

PAPER = Path(__file__).resolve().parents[1]
VERIFY = PAPER.parent / "verification"
KEYS = (20, 26, 32, 34, 36, 40)


def require(ok, what):
    if not ok:
        raise ValueError(what)


def norm(p):
    x, y = p
    return x*x + y*y


def line(walk, region):
    """Make the two computations agree about their question before pairing them."""
    k = walk["k"]
    require(k == region["K"], "different jump limits")
    p = walk["target"]
    require(p == region["P"], f"K={k} different endpoints")
    require(norm(p) == region["norm"] == walk["target_norm"], f"K={k} radius")
    parts = walk["pieces"]
    require(len(parts) == (62 if k == 40 else 1), f"K={k} pieces")
    here = [1, 1]
    for i, part in enumerate(parts):
        require(part["index"] == i and part["start"] == here, f"K={k} join {i}")
        here = part["target"]
        require(2 <= part["min_norm"] <= min(norm(part[t]) for t in ("start", "target"))
                and max(norm(part[t]) for t in ("start", "target"))
                <= part["max_norm"] <= norm(p), f"K={k} radial range {i}")
        require(0 < part["max_step_sq"] <= k, f"K={k} jump bound {i}")
        require(part["points"] == part["inward"] + part["outward"] + 1
                and min(part["inward"], part["outward"]) >= 0,
                f"K={k} jump count {i}")
    require(here == p, f"K={k} last coordinate")
    require(max(d["max_step_sq"] for d in parts) == walk["max_step_sq"] == k,
            f"K={k} longest jump")
    for field in ("inward", "outward"):
        require(walk[field] == sum(d[field] for d in parts), f"K={k} {field}")
    count = 1 + sum(d["points"]-1 for d in parts)
    require(count == walk["points"], f"K={k} counted a join twice?")
    return k, count, walk["inward"], region["runs"], region["cells_past_P"]


def puzzle(part):
    """How much progress did we make on piece 047?"""
    a, b = part["start"], part["target"]
    lo, hi = part["min_norm"], part["max_norm"]
    # sqrt(hi) - sqrt(lo) < 100000. Round outwards.
    thickness = isqrt(hi) + 1 - isqrt(lo)
    require(thickness < 100000, "too thick")
    # The following two descriptive figures are rounded for the reader.
    turn = degrees(atan2(b[0], b[1]) - atan2(a[0], a[1]))
    gain = hypot(*b) - hypot(*a)
    require(round(gain) == 49978 and round(turn) == 19, "wrong detour")
    print(f"Piece 047, {part['points']-1:,} jumps, {part['inward']:,} inward.")
    print(f"Gain {gain:,.3f}, band thinner than {thickness:,}, turn {turn:.3f} degrees.")


def last_three(upper, cells):
    x, y = upper["P"]
    require(upper["K"] == 40 and upper["cells_past_P"] == len(cells) == 3,
            "need three cells above the endpoint")
    for j, p in enumerate(cells, 1):
        point = p["x"], p["row"]
        require(point == (x, y+j), "wrong column or row")
        n = norm(point)
        require(upper["norm"] < n == p["norm"] < upper["n_hi"], "wrong norm")
        d = p["divisor"]
        require(1 < d < n and n % d == 0, "wrong divisor")
    print("Three inside cells beyond the endpoint, one, two and three units up.")


def table(paths, curves, text):
    require(paths["doi"] == "10.5281/zenodo.24600452", "different deposit")
    lower = paths["paths"]
    require(tuple(w["k"] for w in lower) == tuple(u["K"] for u in curves) == KEYS,
            "need both files for all six cases")
    rows = [line(w, u) for w, u in zip(lower, curves)]
    print("K     positions       inward       intervals     farther")
    for k, *values in rows:
        print(k, *(f"{x:>13,}" for x in values))
        rendered = " & ".join([str(k)] + ["$" + f"{x:,}".replace(",", r"\,") + "$"
                                            for x in values]) + r"\\"
        require(text.count(rendered) == 1, f"K={k} table differs")
    total = sum(x[1] for x in rows)
    require(total == 597684171, "total joined positions")
    print(f"Six walks, {total:,} positions (each join counted once).")
    puzzle(lower[-1]["pieces"][47])


def main():
    lower = json.loads((VERIFY/"compare-paths/receipts.json").read_bytes())
    upper = json.loads((VERIFY/"compare-curves/receipt.json").read_bytes())
    text = (PAPER/"main-appendix/06-results-performance.md").read_text(encoding="utf-8")
    table(lower, upper, text)
    tail = json.loads((VERIFY/"compare-curves/tail40.json").read_bytes())
    last_three(upper[-1], tail["past_40"])
    print("Table and endpoint pairs agree. This check reads receipts only.")


if __name__ == "__main__":
    main()
