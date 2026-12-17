"""Recompute the two campaign clocks and the prefix ending at the selected K36 shell."""
import argparse
from collections import Counter
import csv
from datetime import datetime, timedelta
from decimal import Decimal
import json
from pathlib import Path
import re

from archive import COMMON, compare, digest, require

HERE = Path(__file__).resolve().parent
DAYS = ("2026-05-07", "2026-05-08")
COMMIT = "fc52edce6f48d312220f1f4082fc17dee332be56"


def time(utc):
    return datetime.strptime(utc, "%Y-%m-%dT%H:%M:%SZ")


def load(folder):
    sums = (folder / "SHA256SUMS").read_text().splitlines()
    files = ("campaigns.json", "runs.csv")
    data = [(folder / name).read_bytes() for name in files]
    require(sums == [digest(payload) + "  " + name for payload, name in zip(data, files)], "checksum mismatch")
    return json.loads(data[0]), list(csv.DictReader(data[1].decode().splitlines()))


def total(rows, wall):
    return (len(rows), sum(r["verdict"] == "MOAT" for r in rows),
            sum(int(r["ingested"]) for r in rows), sum(Decimal(r["engine_s"]) for r in rows), wall)


def check(metadata, rows):
    require({k: v for k, v in metadata.items() if k != "windows"} == COMMON, "campaign conditions")
    require(len(rows) == len({r["label"] for r in rows}) == len({r["profile_sha256"] for r in rows})
            == 139, "missing or duplicated scans")
    require(Counter(r["width"] for r in rows) == {"32768": 137, "15782": 1, "15790": 1}, "widths")
    shapes = {(r["r_inner"], r["r_outer"]) for r in rows}
    require(len(shapes) == len({r["samples_sha256"] for r in rows}) == 134, "distinct annuli")
    require(len({(r["r_inner"], r["r_outer"], r["samples_sha256"], r["verdict"]) for r in rows})
            == 134, "repeat disagrees")
    for r in rows:
        label = r["label"]
        require(int(r["r_outer"]) - int(r["r_inner"]) == int(r["width"]), label)
        require(r["active"] == r["produced"] == r["ingested"] and int(r["active"]) > 0, label)
        require(r["samples"] == "512" and r["verdict"] in ("SPANNING", "MOAT"), label)
        require(re.fullmatch(r"[0-9]+\.[0-9]{9}", r["engine_s"]) and Decimal(r["engine_s"]) > 0, label)
        require(all(re.fullmatch("[0-9a-f]{64}", r[k]) for k in r if k.endswith("_sha256")), label)

    windows = metadata["windows"]
    require(len(windows) == 2 and [r["date"] for r in rows] == [DAYS[0]] * 60 + [DAYS[1]] * 79, "day order")
    require(time(windows[0]["end_utc"]) < time(windows[1]["start_utc"]), "overlapping campaigns")
    results = {}
    for date, w in zip(DAYS, windows):
        day = [r for r in rows if r["date"] == date]
        require(w["generator_commit"] == COMMIT, "generator")
        start, end = time(w["start_utc"]), time(w["end_utc"])
        require(str(start.date()) == str(end.date()) == date, "window date")
        last, work, count = start, Decimal(0), 0
        for number, row in enumerate(day, 1):
            require(row["row"] == str(number), "row order")
            work += Decimal(row["engine_s"])
            require(bool(row["checkpoint"]) == bool(row["checkpoint_utc"]), "partial checkpoint")
            if row["checkpoint"]:
                stamp = time(row["checkpoint_utc"])
                require(last < stamp <= end and work <= (stamp - last).total_seconds(), "checkpoint clock")
                last, work, count = stamp, Decimal(0), count + 1
        require(work <= (end - last).total_seconds() and count == (0 if date == DAYS[0] else 51), "final clock")
        results[date] = total(day, end - start)

    selected, = [r for r in rows if r["checkpoint"] == "checkpoint_entry_128"]
    require(selected["profile_sha256"].startswith("140d5eca2c0a"), "selected profile")
    require(min(int(r["r_inner"]) for r in rows if r["verdict"] == "MOAT") == 72739560, "lowest tested MOAT")
    require((selected["date"], selected["row"], selected["r_inner"], selected["r_outer"],
             selected["verdict"], selected["engine_s"]) ==
            (DAYS[1], "31", "72739560", "72772328", "MOAT", "318.397060258"), "selected shell")
    prefix = [r for r in rows if r["date"] == DAYS[1] and int(r["row"]) <= int(selected["row"])]
    results["May 8 through row 31"] = total(prefix, time(selected["checkpoint_utc"]) - time(windows[1]["start_utc"]))
    results["Both full campaigns"] = total(rows, results[DAYS[0]][-1] + results[DAYS[1]][-1])
    expected = [
        (60, 11, 1694011240, Decimal("18635.019270541"), timedelta(seconds=20166)),
        (79, 5, 2163661936, Decimal("23847.789626487"), timedelta(seconds=26102)),
        (31, 3, 894325263, Decimal("9855.310612443"), timedelta(seconds=10267)),
        (139, 16, 3857673176, Decimal("42482.808897028"), timedelta(seconds=46268)),
    ]
    require(list(results.values()) == expected, "campaign totals differ")
    return results


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--originals", nargs=2, metavar=("MAY7_DIR", "MAY8_DIR"), type=Path)
    parser.add_argument("--checker", type=Path, help="also run tile_sample_check on the original files")
    args = parser.parse_args()
    if args.checker and not args.originals:
        parser.error("--checker needs --originals")
    meta, rows = load(HERE)
    for title, (n, moat, tiles, seconds, wall) in check(meta, rows).items():
        print(f"{title:20} {n:3} scans  {moat:2} MOAT  {tiles:13,} tiles  {seconds:15} engine s  {wall} elapsed")
    samples = sum(int(r["samples"]) for r in rows)
    print(f"134 distinct annuli. {samples:,} recorded sample checks including repeats.")
    print("The May 8 prefix is included in the full May 8 window.")
    if args.originals:
        compare(args.originals, meta["windows"], rows, args.checker)


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, KeyError) as error:
        raise SystemExit(f"Check failed: {error}") from error
