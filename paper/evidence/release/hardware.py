# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Verify or append compact receipts from the separate CUDA debugging runs."""
import argparse
import gzip
import json
from pathlib import Path
import re
import sys

from collect import check_manifest, load, safe
from verify import CAPTURE, HERE, checksum_text, digest, equal, file_name, fingerprint, parse, require

sys.path.insert(0, str(CAPTURE.parent))
from check_tile_capture import components, prime  # noqa: E402

SHELLS = {36: [(80000000, 80015782), (72739560, 72772328)],
          40: [(855000001, 855262145)], 32: [(101, 2823061)]}
MODES = {"normal": "K1-K4 parent parity", "geo-flags": "K3 geo-flag parity", "k5": "K1-K5 full TileOp parity"}
TOOLS = ("memcheck", "synccheck", "racecheck", "initcheck")
OLD = "3d9342a1d1ff0d8d64934b081045c02e56fe2e1d"


def explain_indices(ri, ro, summary):
    # Re-enumerate the first tile of each K36 shell, including its halo.
    j = (ri-1)//256
    points = [(a, b) for a in range(263) for b in range(j*256-6, j*256+263)
              if ri*ri <= a*a+b*b <= ro*ro and
              (prime(a*a+b*b) if a else b % 4 == 3 and prime(b))]
    packed = sorted(points, key=lambda p: (p[1], p[0]))
    # components() sweeps by second coordinate. Transposition gives that
    # sweep in the CPU order and preserves every pairwise distance.
    xroots, _, _ = components([(b, a) for a, b in points])
    yroots, _, _ = components(packed)
    i = next(i for i, (x, y) in enumerate(zip(xroots, yroots)) if x != y)
    equal(summary, f"diff at tile 0 (i=0, j={j}), prime {i}: cpu_parent={xroots[i]} cuda_parent={yroots[i]}",
          "first parent-index discrepancy")
    print(f"  Inner radius {ri:,}, index {i} names {points[i]} in CPU order and {packed[i]} in bitmap order.")


def explain_tails(folder, run):
    raw = gzip.decompress((folder / file_name(run["capture_sha256"], "capture")).read_bytes())
    equal(digest(raw), run["capture_sha256"], "debug input")
    capture = parse(raw)
    slots = capture["capacities"][1]
    unused = [slots-len(tile["prime_pos"]) for tile in capture["tiles"]]
    # Count 32-byte sectors that include at least one unwritten byte.
    sectors = [sum((n*width+31)//32 for n in unused) for width in (4, 2)]
    equal(sectors, [5368, 2687], "debug position and parent tails")
    print(f"  Unused tails touch {sectors[0]:,} position and {sectors[1]:,} parent sectors.")


def check(item, attempts):
    run = attempts[item["run"]]
    binary = item["binary"]
    k = run["rows"][0]["measurement"]["radii"]["k_sq"]
    equal(run["commit"], item["commit"], "hardware revision")
    equal(run["binaries_sha256"][binary], item["binary_sha256"], "measured executable")
    old = item["commit"] == OLD
    expected = {}
    if binary == "cuda_vs_cpu_diff":
        for ri, ro in SHELLS[k]:
            for mode, message in MODES.items():
                name = f"{mode}-{ri}"
                row = item["tests"][name]
                equal(row["radii"], [ri, ro], "comparison radii")
                equal(row["requested_tiles"], 512, "comparison request")
                if old and mode == "normal":
                    explain_indices(ri, ro, row["summary"])
                    expected[name] = 1
                else:
                    equal(row["summary"], f"cuda_vs_cpu_diff: 512 tile(s) matched {message}", name)
                    expected[name] = 0
                equal(digest((row["summary"]+"\n").encode()), row["log_sha256"], "diff log")
    else:
        require(binary == "cuda_tile_capture" and k == 36, "unexpected capture binary")
        for name in TOOLS:
            row = item["tests"][name]
            equal(row["capture_sha256"], run["capture_sha256"], "instrumented capture output")
            failed = old and name == "initcheck"
            expected[name] = 33 if failed else 0
            summary = "ERROR SUMMARY: 8055 errors" if failed else "ERROR SUMMARY: 0 errors"
            if name == "racecheck":
                summary = "RACECHECK SUMMARY: 0 hazards displayed (0 errors, 0 warnings)"
            equal(row["summary"], summary, name)
    equal({n: r["exit_code"] for n, r in item["tests"].items()}, expected, "saved process outcomes")
    for row in item["tests"].values():
        fingerprint(row["log_sha256"])
    fingerprint(item["original_manifest_sha256"])


def project(label, src, binary, attempts):
    run = attempts[label]
    item = dict(run=label, commit=run["commit"], binary=binary, original_manifest_sha256=check_manifest(src),
                binary_sha256=(src / "program.sha256").read_text().split()[0], tests={})

    def record(name, summary, **extras):
        item["tests"][name] = dict(exit_code=int((src / f"{name}.rc").read_text()), summary=summary,
                                   log_sha256=digest((src / f"{name}.log").read_bytes()), **extras)

    if binary == "cuda_vs_cpu_diff":
        k = run["rows"][0]["measurement"]["radii"]["k_sq"]
        for ri, ro in SHELLS[k]:
            for mode in MODES:
                name = f"{mode}-{ri}"
                record(name, (src / f"{name}.log").read_text().strip(), radii=[ri, ro], requested_tiles=512)
    else:
        version = re.search(r"Version (\d+\.\d+\.\d+\.\d+) \(build (\d+)\)", (src / "version").read_text())
        require(version, "missing Compute Sanitizer version")
        item["version"] = [int(n) for n in version.group(1).split(".")]
        item["build"] = int(version.group(2))
        for name in TOOLS:
            text = (src / f"{name}.log").read_text()
            summary = re.search(r"(?:ERROR SUMMARY: [0-9]+ errors|RACECHECK SUMMARY: [^\n]+)", text)
            require(summary, "missing tool summary")
            record(name, summary.group(0), capture_sha256=digest((src / f"{name}.json").read_bytes()))
    equal(sorted(item["tests"]), sorted(p.stem for p in src.glob("*.rc")), "test inventory")
    check(item, attempts)
    return item


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--folder", type=Path, default=HERE / "hardware")
    parser.add_argument("--measurements", type=Path, default=HERE / "measurements")
    for key in ("diff", "capture"):
        parser.add_argument(f"--{key}", nargs=2, action="append", metavar=("RUN", "DIRECTORY"), default=[])
    args = parser.parse_args()
    attempts = load(args.measurements / "records.json")
    base = args.folder
    index = base / "SHA256SUMS"
    if base.exists():
        equal(index.read_text(), checksum_text(base), "hardware receipts")
    additions = {}
    for items, binary in ((args.diff, "cuda_vs_cpu_diff"), (args.capture, "cuda_tile_capture")):
        for label, directory in items:
            require(re.fullmatch("[a-z][a-z0-9-]*", label), "invalid run name")
            path = base / f"{label}-{binary}.json"
            require(not path.exists() and path not in additions, "choose an unused run name")
            item = project(label, Path(directory), binary, attempts)
            data = (json.dumps(item, indent=2) + "\n").encode()
            safe(data)
            additions[path] = data
    if additions:
        base.mkdir(exist_ok=True)
        for path, data in additions.items():
            path.write_bytes(data)
        index.write_text(checksum_text(base))
    require(index.is_file(), "no hardware receipts")
    for path in sorted(base.glob("*.json")):
        item = load(path)
        check(item, attempts)
        outcomes = [test["exit_code"] for test in item["tests"].values()]
        print(path.name, len(outcomes), "checks,", sum(bool(code) for code in outcomes), "nonzero exits")
        if item["commit"] == OLD and item["binary"] == "cuda_tile_capture":
            explain_tails(args.measurements, attempts[item["run"]])


if __name__ == "__main__":
    main()
