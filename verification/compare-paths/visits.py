# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Read the same pinned, compact inputs as compare.py and count repeat visits."""

import argparse
import csv
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import zipfile

import compare as src


def cuts(filename, result):
    """Read the pairs back and count the possible sites for one large cut.

    For each position i which occurs again, the last visit j to the same
    coordinate is unique. If subsequent i and j both increase by one we
    are reading the very same stretch in the very same direction.
    """
    selections = []
    lengths = {}
    total = previous = saved = 0
    final = -1
    with filename.open(encoding="ascii", newline="") as stream:
        for row in csv.DictReader(stream):
            i, j, x, y, a, u, b, v, cut = map(int, row.values())
            src.require((not total or previous < i) and i < j < result["points"], "pair order")
            src.require(cut == int(i > final), "choice of cuts")
            if cut:
                selections.append([i, j, x, y, a, u, b, v])
                final = j
                saved += j - i
                first = i
                lengths[i] = 0
            if i - first == j - final == lengths[first]:
                lengths[first] += 1
            total += 1
            previous = i
    src.require(total == result["extra"] and saved == result["lost"], "lost jumps")
    src.require(len(selections) == result["cuts"], "number of cuts")
    if selections:
        start, end, *_ = max(selections, key=lambda row: row[1] - row[0])
        src.require(lengths[start] <= end - start, "overlapping copies")
        result["longest_cut"] = [start, end]
        result["common_positions"] = lengths[start]
        out = filename.with_suffix(".cuts.csv")
        with out.open("x", encoding="ascii", newline="") as stream:
            writer = csv.writer(stream, lineterminator="\n")
            writer.writerow(
                [
                    "first",
                    "last",
                    "x",
                    "y",
                    "first_piece",
                    "first_index",
                    "last_piece",
                    "last_index",
                    "common_positions",
                ]
            )
            for rec in selections:
                writer.writerow([*rec, lengths[rec[0]]])
        with out.open("rb") as f:
            result["cut_sha256"] = src.digest(f)


def pieces(data, k, dst):
    names = (
        [src.name_for(40, i) for i in range(62)] + [src.MANIFEST]
        if k == 40
        else [src.name_for(i, 0) for i in src.CLAIMS if i != 40]
    )
    hashes = {
        path: sha
        for sha, path in (
            line.split("  ") for line in src.pinned(data, src.INDEX).read_text().splitlines()
        )
    }
    final, n, _ = src.CLAIMS[k]
    with zipfile.ZipFile(src.pinned(data, src.LARGE if k == 40 else src.SMALL)) as z:
        src.member_names(z, names)
        rows = src.specifications(z, k, hashes)
        src.check_links(rows, final, n)
        dst.write(f"{k} {len(rows)} {n}\n".encode("ascii"))
        for i, (start, end, size, sha) in enumerate(rows):
            name = src.name_for(k, i)
            src.require(0 < z.getinfo(name).file_size <= 160000000, "piece size")
            with tempfile.TemporaryFile() as temp, tempfile.TemporaryFile() as wire:
                with z.open(name) as obj:
                    src.require(src.digest(obj, temp) == hashes[name], "member digest")
                with zipfile.ZipFile(temp) as saved:
                    src.prepare(saved, k, start, end, size, sha, wire)
                shutil.copyfileobj(wire, dst, 1 << 20)
            print("Read", name, size, file=sys.stderr, flush=True)


def count(data, k, engine, target):
    out = target / f"visits-{k}.csv"
    with subprocess.Popen([engine, out], stdin=subprocess.PIPE, stdout=subprocess.PIPE) as p:
        with p.stdin:
            pieces(data, k, p.stdin)
        raw = p.stdout.read()
        src.require(p.wait() == 0, "reconstruction failed")
    report = json.loads(raw)
    n = src.CLAIMS[k][1]
    histogram = {int(r): t for r, t in report["multiplicities"].items()}
    src.require(n == report["points"] == sum(r * t for r, t in histogram.items()), "total")
    src.require(
        sum(histogram.values()) == report["unique"] == n - report["extra"], "distinct coordinates"
    )
    src.require(sum(t for i, j, t in report["pairs"]) == report["extra"], "pair totals")
    src.require(1 < report["loop_free"] <= report["unique"], "erased total")
    with out.open("rb") as g:
        report["witness_sha256"] = src.digest(g)
    report["k"] = k
    report["doi"] = src.DOI
    report["last"] = src.CLAIMS[k][0]
    cuts(out, report)
    record = json.dumps(report, indent=2, sort_keys=True) + "\n"
    with (target / f"visits-{k}.json").open("x") as f:
        f.write(record)
    print(
        "K",
        k,
        "positions",
        n,
        "different",
        report["unique"],
        "extra",
        report["extra"],
        "after erasure",
        report["loop_free"],
        "cuts",
        report["cuts"],
        flush=True,
    )
    return report


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("program", type=Path)
    parser.add_argument("out", type=Path)
    parser.add_argument("--k", nargs="+", type=int, choices=src.CLAIMS, default=list(src.CLAIMS))
    parser.add_argument("--match", action="store_true", help="compare with visits.json")
    args = parser.parse_args()
    src.require(len(set(args.k)) == len(args.k), "repeated input")
    args.out.mkdir(exist_ok=True, parents=True)
    if args.match:
        expected = json.loads(Path(__file__).with_name("visits.json").read_text(encoding="ascii"))
    for k in args.k:
        result = count(args.directory, k, args.program.resolve(), args.out)
        if args.match:
            src.require(result == expected[str(k)], "visit count receipt")
