"""Check the published TileOp data. No CUDA, network access or package installs."""
import argparse
from bisect import bisect_left
from collections import Counter, defaultdict
import csv
import gzip
from hashlib import sha256
import json
from pathlib import Path
import struct
import subprocess
import tempfile

from bz import check as check_bz
from grid import constants_hash, reconstruct

HERE = Path(__file__).resolve().parent
FJ64 = "92b8b0ea7ae8703a3fae4f7a1581dd0d04e041bde4eb1d23621a8f39846e909c"


def require(ok, reason):
    if not ok:
        raise ValueError(reason)


def digest(payload):
    return sha256(payload).hexdigest()


def geometry(record):
    return tuple(int(record[name]) for name in ("k_sq", "r_inner", "r_outer"))


def check_files():
    expected = {}
    for line in (HERE / "SHA256SUMS").read_text().splitlines():
        value, name = line.split("  ")
        require(name not in expected, f"duplicate checksum for {name}")
        expected[name] = value
    names = {"records.json", "runs.csv"}
    for folder in ("samples", "witnesses", "summaries"):
        names.update(p.relative_to(HERE).as_posix() for p in (HERE / folder).iterdir()
                     if p.is_file() and not p.name.startswith("."))
    require(names == set(expected), "unexpected or missing data files")
    for name in sorted(names):
        require(digest((HERE / name).read_bytes()) == expected[name], f"checksum failed for {name}")
    print(f"SHA-256 matched for {len(names)} data files.")


def check_tables(repo):
    for name in ("cpp-campaign-v2/include/campaign/fj64_table.h",
                 "cuda-campaign-v2-sqrt-36/include/cuda_campaign/fj64_table.cuh"):
        source = repo / "tiles-maxxing" / name
        if not source.is_file():
            raise SystemExit(f"Missing {name}. Restore FJ64 per distribution/README.md. "
                             "To inspect only the recorded runs, use python3 -B "
                             "paper/evidence/tested-source/verify.py --records-only from the root.")
        src = source.read_text()
        body = src.split("kFj64Table[262144] = {", 1)[1].split("}", 1)[0]
        values = [int(x) for x in body.split(",") if x.strip()]
        require(digest(struct.pack("<262144H", *values)) == FJ64, f"FJ64 mismatch in {name}")


def check_record(r, row):
    tag = r["id"]
    g, t, assets = r["radii"], r["tiles"], r["assets"]
    k, inner, outer = geometry(g)
    require(tag == "P-" + r["source_sha256"]["profile"][:12], tag)
    require(g["width"] == outer - inner and r["region"] == "full-octant", tag)
    require(r["hashes"]["constants"] == constants_hash(k, inner, outer), tag)
    require(r["hashes"]["mr_witness"] == FJ64, tag)
    require(0 < t["ingested"] <= t["produced"] <= t["active"], tag)
    full = t["ingested"] == t["active"]
    require((full and not r["early_exit_taken"]) or (
        not full and r["early_exit_enabled"] and r["early_exit_taken"]
        and r["verdict"] == "SPANNING"), f"{tag} stopping rule")
    require(r["verdict"] in ("SPANNING", "MOAT"), tag)
    required = {"k1_cand_overflow_count", "k4_prime_overflow_count",
                "k4_group_overflow_count", "k5_port_overflow_count"}
    require(r["overflow_counters"] == dict.fromkeys(required, 0), f"{tag} device overflow")
    require(r["host_tileop_counters"]["emitted_overflow_bit_count"] == 0, f"{tag} host overflow")
    require(r["bz"]["override_used"] == ("--allow-uncertified-boundary-band" in r["argv_basenames"]), tag)
    require(r["bz"]["checked"] == r["bz"]["clean"] == (not r["bz"]["override_used"]),
            f"{tag} runtime boundary state")
    pf = r["postflight"] or {}
    status = pf.get("status", "unavailable")
    if status in ("SPAN_PROOF_PASS", "TILE_SAMPLE_AUDIT_PASS"):
        require("sample_set" in assets and not pf["errors"], tag)
        require(("witness" in assets) == (status == "SPAN_PROOF_PASS"), tag)
        selected = pf["selected_bz"]
        require(geometry(selected) == geometry(g) and selected["checked"] and selected["clean"]
                and not selected["override_used"], tag)
        require(r["bz"]["override_used"] == ("external_bz" in assets), tag)
    if status == "SPAN_PROOF_PASS":
        require(any("binding missing" in w for w in pf["warnings"]), f"{tag} binding warning")
    if status == "REJECT":
        require(pf["errors"] and not assets, tag)
    timers = r["timings_seconds"]
    projected = dict(id=tag, series=" + ".join(r["series"]), **g, verdict=r["verdict"],
                     saved_grade=status, runtime_bz_override=int(r["bz"]["override_used"]),
                     samples=512 if "sample_set" in assets else 0,
                     witness_points=assets.get("witness_points", ""),
                     early_exit=int(r["early_exit_taken"]), **t, total_s=timers["total"],
                     dispatch_s=timers["cuda_k1_k5"], composition_s=timers["compositor"],
                     rss_kib=r["rss_kib"], gpu=r["device"]["name"], target=r["build"]["cuda_arch"],
                     profile_commit=r["build"]["commit"], generator_commit=r["generator_commit"])
    require(row == {key: "" if val is None else str(val) for key, val in projected.items()},
            f"{tag} disagrees with runs.csv")
    return status


def check_log(path, key, original_hash):
    text = path.read_bytes()
    require(digest(text) == original_hash, f"{path.name} original hash")
    k, inner, outer = key
    require(f"R_inner={inner} R_outer={outer} K={k} ".encode() in text, path.name)
    for zone, items in check_bz(*key).items():
        norms = [item["norm"] for item in items]
        line = f"{zone}: candidate_count={len(norms)} candidates={norms}"
        require(line.encode() in text and f"{zone}: gaussian_prime_norm_count=0".encode() in text,
                f"{path.name} and integer arithmetic disagree")


def check_summaries():
    base = HERE / "summaries"
    links = json.loads((base / "sources.json").read_bytes())
    output = (base / "late.stdout.txt").read_bytes()
    require(digest(output) in links["late"]["source_sha256"].values(), "late stdout hash")
    for name in ("late", "timeout"):
        with (base / f"{name}.tsv").open() as f:
            row, = csv.DictReader(f, delimiter="\t")
        key = geometry(row)
        require(key == (40, 840000000, 840720896 if name == "late" else 840786432), name)
        bz_hash, = [v for k, v in links[name]["source_sha256"].items() if k.endswith(".bz.log")]
        check_log(base / f"{name}.bz.txt", key, bz_hash)
        if name == "late":
            require(row["verdict"] == "SPANNING" and row["early_exit_taken"] == "1", name)
            for what, field in [("active tiles", "active"), ("produced tiles", "produced"),
                                ("ingested tiles", "ingested"), ("ingested columns", "ingested_columns"),
                                ("VERDICT", "verdict")]:
                require(f"{what}: {row[field]}".encode() in output, field)
            require(f"t_total={float(row['total_s'])}s".encode() in output, "late timer")
            late = row
        else:
            require(row["run_rc"] == "124" and row["timeout_s"] == row["elapsed_s"] == "7200"
                    and not row["verdict"], "timeout must have no verdict")
    return late


def check_grid(key, group, counts, legacy):
    old = any("grid_hash_schema" not in r["hashes"] for r in group)
    offsets, hashes = reconstruct(*key, legacy=old and legacy)
    for r in group:
        schema = r["hashes"].get("grid_hash_schema", "coordinate_list")
        if schema == "coordinate_list" and not legacy:
            continue
        require(r["hashes"]["grid"] == hashes[schema], f"{key} grid digest mismatch")
    for t in counts:
        require(offsets[-1] == t["active"], f"{key} grid size")
        require(offsets[t["columns_ingested"]] == t["ingested"], f"{key} prefix")
        pos = bisect_left(offsets, t["produced"])
        require(pos < len(offsets) and offsets[pos] == t["produced"], f"{key} production boundary")


def run(binary, args, expected):
    proc = subprocess.run([binary, *args], text=True, capture_output=True, check=False)
    require(proc.returncode == 0 and expected in proc.stdout, proc.stdout + proc.stderr or str(binary))


def check_paths(rows, build):
    old = json.loads((HERE / "summaries/k36-path.json").read_bytes())
    paths = [("witnesses/k36-r73339843-w32768.json", old["certificate_sha256"], old["points"],
              geometry(old["radii"]))]
    for row in rows:
        a = row["assets"]
        if "witness" in a:
            paths.append((a["witness"], row["source_sha256"]["span_certificate"],
                          a["witness_points"], geometry(row["radii"])))
    require(len(set(paths)) == 2, "expected two distinct paths")
    for name, fingerprint, count, key in sorted(set(paths)):
        payload = (HERE / name).read_bytes()
        cert = json.loads(payload)
        require(geometry(cert) == key and digest(payload) == fingerprint, name)
        require(cert["region"] == "full-octant" and len(cert["path"]) == count, name)
        check_bz(*key)
        if key == geometry(old["radii"]):
            require(cert["path"][0] == old["first"] and cert["path"][-1] == old["last"], name)
        if build:
            run(build / "span_cert_check", [HERE / name], f"span certificate PASS: points={count}")
            print(f"Verified {name} ({count:,} coordinates).")
    return old


def check_samples(rows, build):
    checked = set()
    for row in rows:
        a = row["assets"]
        if "sample_set" not in a:
            continue
        stem = a["sample_set"]
        key = geometry(row["radii"])
        manifest = HERE / "samples" / f"{stem}.manifest.json"
        m = json.loads(manifest.read_bytes())
        require(geometry(m) == key and m["claim_id"] == stem and m["sample_count"] == 512, stem)
        require(str(m["seed"]) == a["sample_seed"], f"{stem} seed")
        data = gzip.decompress((HERE / "samples" / f"{stem}.jsonl.gz").read_bytes())
        require(digest(data) == row["source_sha256"]["tile_samples"], f"{stem} original hash")
        if stem in checked:
            continue
        seen = set()
        classes = Counter()
        for line in data.splitlines():
            sample = json.loads(line)
            require(geometry(sample) == key and sample["sample_plan"]["seed"] == m["seed"], stem)
            for label in ("claim_id", "width", "region"):
                require(sample[label] == m[label], f"{stem} {label}")
            classes[sample["sample_class"]] += 1
            seen.add((sample["tile"]["i"], sample["tile"]["j"]))
        require(classes == m["class_counts"], f"{stem} sample classes")
        require(len(seen) == len(data.splitlines()) == 512, f"{stem} repeated or missing tiles")
        if build:
            with tempfile.TemporaryDirectory() as folder:
                target = Path(folder) / f"{stem}.jsonl"
                target.write_bytes(data)
                run(build / "tile_sample_check", ["--manifest", manifest, "--samples", target],
                    "tile sample check PASS: checked=512 manifest=checked")
            print(f"Regenerated 512 reports for {stem}.", flush=True)
        checked.add(stem)
    require(len(checked) == 21, "expected 21 distinct sample files")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--build", type=Path, help="directory containing span_cert_check and tile_sample_check")
    mode.add_argument("--inventory", action="store_true", help="skip C++ path and tile regeneration")
    parser.add_argument("--grids", action="store_true", help="reconstruct all grids and tower hashes")
    parser.add_argument("--legacy-grids", action="store_true", help="also stream older coordinate hashes (slow)")
    args = parser.parse_args()
    check_files()
    check_tables(HERE.parents[1])
    rows = json.loads((HERE / "records.json").read_bytes())
    with (HERE / "runs.csv").open() as f:
        csv_rows = list(csv.DictReader(f))
    require(len(csv_rows) == len(rows) == len({r["id"] for r in rows}) == 38, "profile count")
    by_geometry = defaultdict(list)
    grades = Counter()
    for r, row in zip(rows, csv_rows):
        grades[check_record(r, row)] += 1
        key = geometry(r["radii"])
        by_geometry[key].append(r)
        if "external_bz" in r["assets"]:
            check_log(HERE / r["assets"]["external_bz"], key, r["source_sha256"]["bz_log"])
    require(grades == {"SPAN_PROOF_PASS": 4, "TILE_SAMPLE_AUDIT_PASS": 12,
                       "REJECT": 10, "unavailable": 12}, "saved evidence classes")
    require(len(by_geometry) == 25 and sum(r["early_exit_taken"] for r in rows) == 5, "coverage")
    require(sum("sample_set" in r["assets"] for r in rows) == 28, "sample file count")
    require(sum("external_bz" in r["assets"] for r in rows) == 2, "K40 log count")
    for key in by_geometry:
        check_bz(*key)
    late = check_summaries()
    old = check_paths(rows, args.build)
    print("Checked 38 profiles across 25 geometries, two summary rows and exact BZ intervals.")
    if args.grids or args.legacy_grids:
        for key, group in by_geometry.items():
            check_grid(key, group, [r["tiles"] for r in group], args.legacy_grids)
        check_grid(geometry(old["radii"]), [], [old["tiles"]], False)
        counts = {field: int(late[field]) for field in ("active", "produced", "ingested")}
        counts["columns_ingested"] = int(late["ingested_columns"])
        check_grid(geometry(late), [], [counts], False)
        print("Grid counts and prefixes matched for 27 geometries with recorded counts.")
        print("Checked tower hashes" + (" and older coordinate hashes." if args.legacy_grids else "."))
    check_samples(rows, args.build)
    if args.inventory:
        print("Inventory only. C++ path checks and tile regeneration were skipped.")
    else:
        print("Verified two paths and 21 distinct files of 512 reports. No complete negative certificate.")


if __name__ == "__main__":
    main()
