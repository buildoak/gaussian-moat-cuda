"""Compare the extracts with the original campaigns, if available locally."""
import csv
from decimal import Decimal
from hashlib import sha256
import json
from pathlib import Path
import re
import subprocess


COMMON = {
    "k_sq": 36, "claim": "static annulus", "region": "full-octant", "telemetry": "audit",
    "device": "NVIDIA GeForce RTX 4090", "profile_commit": "unknown",
    "early_exit_enabled": False, "early_exit_taken": False, "boundary_checked": True,
    "boundary_clean": True, "boundary_override": False, "overflows": 0,
}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def digest(data):
    return sha256(data).hexdigest()


def paths(folder, label):
    # Never use paths embedded in a historic command, profile or manifest.
    require(re.fullmatch(r"[a-z0-9_]+", label), "invalid row label")
    stem = label + "_."
    return {
        "profile": folder / "profiles" / (stem + "profile.json"),
        "boundary": folder / "bz" / (stem + "bz.log"),
        "manifest": folder / "samples" / (stem + "sample-manifest.json"),
        "samples": folder / "samples" / (stem + "samples.jsonl"),
        "check": folder / "samples" / (stem + "sample-check.log"),
    }


def primary(row, folder):
    label = row["label"]
    files = {k: p.read_bytes() for k, p in paths(folder, label).items()}
    p = json.loads(files["profile"], parse_float=Decimal)
    m = json.loads(files["manifest"])
    bz = json.loads(files["boundary"])
    ri, ro, width = (int(row[k]) for k in ("r_inner", "r_outer", "width"))
    shape = dict(k_sq=36, r_inner=ri, r_outer=ro, width=width)
    require(row["status"] == "clean" and all(row[k] == "0" for k in
            ("bz_rc", "run_rc", "sample_check_rc", "overflow_total", "emitted_overflow")), label)
    require(p["radii"] == shape and p["verdict"] == row["verdict"], label)
    require(p["region"] == "full-octant" and p["telemetry_level"] == "audit", label)
    require(p["early_exit_enabled"] is False and p["early_exit_taken"] is False, label)
    require(p["build"]["commit"] == "unknown" and p["device"]["name"] == "NVIDIA GeForce RTX 4090", label)
    require(p["timings_seconds"]["total"] == Decimal(row["total_s"]), label)
    require(all(p["tiles"][k] == int(row[k]) for k in ("active", "produced", "ingested")), label)
    for k in ("overflow_counters", "host_tileop_counters"):
        require(p[k] and all(v == 0 for v in p[k].values()), label)
    require(p["bz"]["checked"] is True and p["bz"]["clean"] is True
            and p["bz"]["override_used"] is False and p["bz"]["bad_norm_count"] == 0, label)
    require(bz["k_sq"] == 36 and bz["r_inner"] == ri and bz["r_outer"] == ro
            and bz["bz_clean"] is True and bz["bad_norm_count"] == 0, label)
    require(all(m[k] == v for k, v in shape.items()) and m["seed"] == p["stats_v2"]["sample_seed"], label)
    require(int(row["sample_checked"]) == m["sample_count"] == p["stats_v2"]["tile_samples_written"]
            == len(files["samples"].splitlines()) == 512, label)
    require(files["check"].strip() == b"tile sample check PASS: checked=512 manifest=checked", label)
    return {k + "_sha256": digest(v) for k, v in files.items()}


def extract(folder, expected=None):
    source = {name: (folder / name).read_bytes() for name in
              ("GENERATOR.txt", "DONE", "driver.log", "summary.tsv")}
    fingerprints = {name: digest(raw) for name, raw in source.items()}
    if expected is not None:
        require(fingerprints == expected["sha256"], "archive window checksum mismatch")
    gen = source["GENERATOR.txt"].decode().splitlines()
    start = gen[0].removeprefix("started=")
    end = source["DONE"].decode().splitlines()[0].removeprefix("finished=")
    commit, = [s.removeprefix("commit=") for s in gen if s.startswith("commit=")]
    require(any(s.startswith("NVIDIA GeForce RTX 4090,") for s in gen), "generator device")
    driver = source["driver.log"].decode().splitlines()
    require(driver[0] == "started=" + start, "driver start")
    lines = source["summary.tsv"].decode().splitlines()
    # The line after a driver checkpoint is the complete corresponding summary row.
    marks = {}
    for index, line in enumerate(driver):
        if line.startswith("checkpoint_"):
            number = lines.index(driver[index + 1])
            require(number and number not in marks, "ambiguous checkpoint")
            marks[number] = line.split("=", 1)

    rows = []
    for number, row in enumerate(csv.DictReader(lines, delimiter="\t"), 1):
        hashes = primary(row, folder)
        mark, utc = marks.get(number, ("", ""))
        rows.append(dict(date=start[:10], row=str(number), phase=row["phase"], label=row["label"],
                         r_inner=row["r_inner"], width=row["width"], r_outer=row["r_outer"],
                         verdict=row["verdict"], active=row["active"], produced=row["produced"],
                         ingested=row["ingested"], engine_s=row["total_s"], samples=row["sample_checked"],
                         checkpoint=mark, checkpoint_utc=utc, **hashes))
    metadata = dict(start_utc=start, end_utc=end, generator_commit=commit,
                    sha256=fingerprints)
    return metadata, rows


def compare(roots, windows, rows, checker):
    require(len(roots) == len(windows), "missing archive")
    files = []
    for folder, window in zip(roots, windows):
        original, scans = extract(folder, window)
        require(original == window, "archive window mismatch")
        require(scans == [r for r in rows if r["date"] == window["start_utc"][:10]], "archive row mismatch")
        files.extend(paths(folder, r["label"]) for r in scans)
    print(f"Matched {len(files)} original profiles, boundary logs, manifests, sample files and check logs.")
    if checker:
        for bundle in files:
            result = subprocess.run([str(Path(checker).resolve()), "--manifest", bundle["manifest"],
                                     "--samples", bundle["samples"]], capture_output=True)
            require(result.returncode == 0 and b"tile sample check PASS: checked=512 manifest=checked"
                    in result.stdout + result.stderr, "CPU sample check failed for " + bundle["manifest"].name)
        print(f"CPU checker passed for {len(files) * 512:,} saved reports.")
