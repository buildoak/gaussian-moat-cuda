# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Check the archived width probes and the diagram inputs without repeating a scan."""

import argparse
import csv
import gzip
from hashlib import sha256
import json
from pathlib import Path
from runpy import run_path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
DATA = HERE / "measurements"
SWEEPS = HERE / "sweeps"
WALKS = {"cal36-w15787": 10333, "edge36-w32768": 42908, "edge36-w65536": 62636}


def require(ok, message):
    if not ok:
        raise ValueError(message)


def inventory(folder, expected):
    manifest = (folder / "SHA256SUMS").read_bytes()
    require(sha256(manifest).hexdigest() == expected, f"{folder.name} inventory changed")
    for line in manifest.decode().splitlines():
        digest, name = line.split()
        payload = (folder / name).read_bytes()
        require(sha256(payload).hexdigest() == digest, name)
        if name.endswith(".gz"):
            raw = gzip.decompress(payload)
            require(sha256(raw).hexdigest() == name.split(".")[0], f"uncompressed {name}")


def table(name):
    with (DATA / name).open(newline="", encoding="utf-8") as stream:
        return list(csv.DictReader(stream))


def audit(run, attempt, row, index):
    name = row["id"]
    profile, hashes = row["measurement"], row["original_sha256"]
    radii, tiles = profile["radii"], profile["tiles"]
    require(index["commit"] == attempt["commit"] == profile["build"]["commit"], name)
    require(index["gpu"] == attempt["gpu"] == profile["device"]["name"], name)
    require(all(int(index[k]) == v for k, v in radii.items()) and radii["k_sq"] == 36, name)
    require(tiles["produced"] == tiles["ingested"] == tiles["active"] == int(index["active"])
            and not profile["early_exit_taken"] and not any(profile["overflow_counters"].values()),
            f"incomplete coverage or overflow in {name}")
    boundary = profile["bz"]
    require(boundary["checked"] and boundary["clean"] and not boundary["override_used"], name)
    require(index["verdict"] == profile["verdict"] and index["grade"] == row["report"]["status"],
            f"verdict or grade in {name}")
    digest = hashes["samples.tiles.jsonl"]
    require(index["samples_sha256"] == digest, f"sample reference in {name}")
    samples = gzip.decompress((DATA / (digest + ".samples.gz")).read_bytes()).splitlines()
    require(len(samples) == int(index["samples"]) == 512, f"sample size in {name}")
    if index["verdict"] == "MOAT":
        require(index["grade"] == "TILE_SAMPLE_AUDIT_PASS" and not index["path_sha256"]
                and "span-cert.json" not in hashes, f"unexpected path or grade in {name}")
        return None

    require(index["verdict"] == "SPANNING" and index["grade"] == "SPAN_PROOF_PASS", name)
    if run == "probe":
        first = row["detector"]
        require(first["verdict"] == "SPANNING" and all(first["original_sha256"][f] == hashes[f]
                for f in ("samples.tiles.jsonl", "samples.manifest.json")), f"detector in {name}")
    require(index["path_sha256"] == hashes["span-cert.json"], f"path reference in {name}")
    file = DATA / (index["path_sha256"] + ".path.gz")
    walk = json.loads(gzip.decompress(file.read_bytes()))
    require(all(walk[k] == radii[k] for k in ("k_sq", "r_inner", "r_outer")), name)
    require(len(walk["path"]) == int(index["points"]), name)
    return file


def check(walks):
    inventory(DATA, "c01ade696951b38e3a4dac7394419975899b1c3287b909d2788099a0c32b2db2")
    inventory(SWEEPS, "47387f5777080846fe98229f55d0b60e0ddd41d8b84ae15792fc3ef4d466996d")
    attempts = json.loads((DATA / "records.json").read_bytes())
    failed, *blocked = attempts["probe-start"]["unfinished"]
    require(failed["id"] == "cal36-w15788" and failed["execution_status"] == "FAILED"
            and len(blocked) == 4 and all(r["execution_status"] == "BLOCKED_DEPENDENCY"
                                         for r in blocked), "first attempt")
    processes = table("probe.csv")
    stop, = [r for r in processes if r["execution_status"] == "FAILED"]
    require(stop["process_sha256"] == failed["process_sha256"] and not stop["verdict"],
            "interrupted process")
    print("probe-start stopped at 15,788 without a verdict. Four widths did not start.")
    index = {(r["run"], r["row"]): r for r in table("runs.csv")}
    require(len(index) == 12, "completed rows")
    negative = index["probe", "cal36-w15788"]
    require(negative["verdict"] == "MOAT" and negative["ingested"] == "15450740",
            "15,788 detector")
    saved = {}
    for run, attempt in attempts.items():
        for row in attempt["rows"]:
            name = row["id"]
            file = audit(run, attempt, row, index.pop((run, name)))
            if file and name in WALKS:
                require(saved.setdefault(name, file) == file, f"repeat differs in {name}")
    require(not index and saved.keys() == WALKS.keys(), "missing audit")
    print("PASS 12 completed audits, each with 512 saved samples. The two 15,787 paths agree.")
    print("probe recorded no crossing at 15,788. A sample alone cannot establish this.")
    island = ROOT / "paper/diagrams/data/island"
    require((island / "crossing.json.gz").read_bytes() == saved["edge36-w65536"].read_bytes(),
            "diagram walk")
    for name in ("island.cut", "checked.json", "primes.json"):
        require((island / name).read_bytes() == (ROOT / "verification/island" / name).read_bytes(), name)
    print("PASS all four island diagram inputs match.")
    for name in ("edge65536", "wide36"):
        manifest = json.loads((SWEEPS / (name + ".manifest.json")).read_bytes())
        record = (SWEEPS / (name + ".json")).read_bytes()
        require(manifest["case"] == name and manifest["record_sha256"] == sha256(record).hexdigest(),
                f"wrong {name} sweep record")
    ends = json.loads((SWEEPS / "wide36.ends.json").read_bytes())
    archive = (SWEEPS / "wide36-cuts.tar.xz").read_bytes()
    require(ends["archive_sha256"] == sha256(archive).hexdigest()
            and ends["record_sha256"] == sha256((SWEEPS / "wide36.json").read_bytes()).hexdigest(),
            "wide sweep join")
    print("PASS sweep hashes and both K=36 manifests. No joins were repeated.")
    if walks:
        check_path = run_path(str(ROOT / "verification/direct-walk/verify.py"))["check_path"]
        for name, file in saved.items():
            walk = json.loads(gzip.decompress(file.read_bytes()))
            require(len(walk["path"]) == WALKS[name], f"point count in {name}")
            check_path(walk)
            print(f"PASS {name}, {WALKS[name]:,} points, primes, jumps and collars.")
    else:
        print("Use --walks to test the three crossing witnesses. No scan was repeated.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--walks", action="store_true", help="also verify the three prime walks")
    check(parser.parse_args().walks)
