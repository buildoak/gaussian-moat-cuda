# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Check the six settings of the outer circle experiment against the walks and scans."""
import csv
import json
from decimal import Decimal, getcontext
from hashlib import sha256
from io import StringIO
from math import isqrt
from pathlib import Path

import check as paths

HERE = Path(__file__).resolve().parent


def experiment(case):
    site = HERE.parent / "evidence" / f"{case}.json"
    raw = site.read_bytes()
    scan = json.loads(raw, object_pairs_hook=paths.unique)
    doc = paths.load(case)
    walk = doc["path"]
    x, y = walk[-1]["a"], walk[-1]["b"]
    m = x * x + y * y
    k, inner, t = doc["k_sq"], doc["r_inner"], doc["r_outer"]
    wide = scan["outer"]
    assert [x, y] == scan["farthest"] and m == scan["max_inner_connected_norm_sq"]
    assert m == max(q["a"] ** 2 + q["b"] ** 2 for q in walk)
    assert t + 1 == scan["first_outer_without_candidate_crossing"] <= wide
    assert k == scan["k_sq"] and inner == scan["inner"]
    assert scan["result"] == "NO_CROSSING_IN_SUPERGRAPH"
    assert int(Decimal(m).sqrt() + Decimal(k).sqrt()) == t
    row = dict(k=k, inner=inner, t=t, wide=wide, a=x, b=y, bound=str(m), jumps=len(walk) - 1)
    table = []
    for radius in (t, t + 1):
        lower = radius**2 + k - isqrt(4 * k * radius**2)
        edge = Decimal(radius) - Decimal(k).sqrt()
        distance = Decimal(m).sqrt()
        gap = distance - edge
        assert int((edge * edge).to_integral_value(rounding="ROUND_CEILING")) == lower
        assert (m >= lower) == (gap >= 0) == (radius == t)
        table.append([
            k, inner, radius, x, y, m, lower, m - lower, format(edge, ",.6f"),
            format(distance, ",.6f"), format(abs(gap), ".6f"),
            "yes" if m >= lower else "no, given scan", len(walk) - 1, wide,
            sha256(raw).hexdigest(),
        ])
    return row, table


def main():
    if not __debug__:
        raise RuntimeError("Use Python with assertions enabled.")
    getcontext().prec = 60
    stream = StringIO()
    writer = csv.writer(stream, delimiter="\t", lineterminator="\n")
    writer.writerow([
        "K", "inner radius", "outer radius", "x", "y", "M", "L", "M minus L",
        "finishing band edge", "distance from origin", "gap", "crossing", "jumps",
        "scan radius", "SHA-256 of scan JSON",
    ])
    rows = []
    for case in ("high", "lower", "k40"):
        row, table = experiment(case)
        rows.append(row)
        writer.writerows(table)
    assert stream.getvalue() == (HERE / "radii.tsv").read_text(encoding="utf-8")
    page = (HERE / "index.html").read_text(encoding="utf-8")
    assert page.count("\nconst rows = ") == 1
    encoded = page.split("\nconst rows = ")[1].splitlines()[0]
    assert json.loads(encoded, object_pairs_hook=paths.unique) == rows
    print("The six settings agree with all three recorded walks and scan maxima.")


if __name__ == "__main__":
    main()
