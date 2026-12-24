"""Go back just three jumps from J. Check all three endings on prime coordinates.

An upper bound does not enter this test. The optional final comparison
reads the answers of two large computations, not their intermediate steps.
"""
import argparse
import json
from pathlib import Path
import tempfile

from last_metre import SCALE, floor_width, strict_interval
from verify import (HERE, EVIDENCE, SUPPLEMENT, J, bound_bytes, check_external, check_one_more,
                    check_path, checksums, load_sweep, match_far40, match_sweep,
                    match_tip, norm, point, require, unique)

F = (2, -14)
TAILS = {
    "J": [(0, -10), (-3, -5), (0, 0)],
    "L": [(7, -11), (11, -7), (14, -2)],
    "H": [(7, -11), (11, -7), (17, -9), (20, -4)]
}
TICKS = {"J": 208012409156635343, "L": 208012033673057768, "H": 208010737488351657}


def translate(offset):
    return J[0]+offset[0], J[1]+offset[1]


def endings(walk):
    require(list(map(point, walk["path"][-4:])) == list(map(translate, [F]+TAILS["J"])),
            "wrong last three jumps to J")
    common = walk["path"][:-3]
    require(len(common) == 184310, "wrong prefix length")
    yield "J", walk
    for name in ("L", "H"):
        end = [dict(zip(("a", "b"), translate(p))) for p in TAILS[name]]
        yield name, dict(walk, source="three jumps before J, ending at "+name,
                         path=common+end, r_outer=855000001+TICKS[name]//SCALE)


def stage(jump, p):
    """The factor chain for jump 3,210."""
    require(jump == 3210 and p == (98289106, 849338855), "wrong position for 410041")
    n = norm(p)
    require(n == 731037238970990261 and n-1 == 4*5*3631*10066610286023 and
            10066610286023-1 == 2*43*23789*4920493 and 4920493-1 == 12*410041,
            "incorrect factor chain")


def check_binding(walk, maxima):
    match_sweep("far40", walk, maxima["J"], load_sweep("far40"))
    table = checksums(SUPPLEMENT/"SHA256SUMS")
    key = "except-two.json"
    report = json.loads(bound_bytes(SUPPLEMENT/key, table[key]), object_pairs_hook=unique)
    original = checksums(EVIDENCE/"SHA256SUMS")["k40.json"]
    require(report["schema"] == "two-ends-v1" and report["original_sha256"] == original
            and report["index"] == 10 and
            list(map(tuple, report["ignored"])) == [J, translate(TAILS["L"][-1])],
            "expected the second run of piece 10")
    row = report["record"]
    require(tuple(row["farthest"]) == translate(TAILS["H"][-1]) and
            row["max_inner_connected_norm_sq"] == maxima["H"], "wrong residual maximum")
    print("Compared with the two records. See the supplement for the contact checks.")


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--span-checker", type=Path, help="also run the compiled checker")
    p.add_argument("--out", type=Path, help="new directory for three full coordinate files")
    p.add_argument("--match-sweep", action="store_true", help="compare with both scans")
    opt = p.parse_args()
    name = "far40.json"
    data = bound_bytes(HERE/name, checksums(HERE/"SHA256SUMS")[name])
    walk = json.loads(data, object_pairs_hook=unique)
    stage(3210, point(walk["path"][3210]))
    maxima = {}
    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(tmp)
        if opt.out:
            opt.out.mkdir(parents=True, exist_ok=False)
        for label, doc in endings(walk):
            peak, inward = check_path(doc)
            if label == "J":
                match_far40(doc, peak, inward)
            match_tip("far40", doc, peak, translate(TAILS[label][-1]))
            check_one_more(doc)
            tick = TICKS[label]
            require(floor_width(peak, SCALE) == tick and strict_interval(peak, SCALE, tick),
                    "incorrect decimal boundary")
            steps = len(doc["path"])-1
            full = sum((x-u)**2+(y-v)**2 == 40 for (x, y), (u, v) in
                       zip(map(point, doc["path"]), map(point, doc["path"][1:])))
            require((steps, inward, full) == ((184313, 67137, 44638) if label == "H"
                                             else (184312, 67136, 44637)), "wrong jump counts")
            print(f"PASS {label}   {steps:,} jumps   inward {inward:,}   full {full:,}"
                  f"   norm {peak}   width {tick//SCALE}.{tick%SCALE:012}…", flush=True)
            maxima[label] = peak
            if opt.span_checker or opt.out:
                path = (opt.out or folder)/(label+".json")
                payload = data if label == "J" else (json.dumps(doc, separators=(",", ":"))+"\n").encode()
                with path.open("xb") as out:
                    out.write(payload)
                if opt.span_checker:
                    check_external(opt.span_checker.resolve(), path, doc, folder, True)
    if opt.match_sweep:
        check_binding(walk, maxima)


if __name__ == "__main__":
    main()
