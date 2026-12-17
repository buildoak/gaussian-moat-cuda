# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Read the separate RunPod regression matrix without changing any saved grade."""
import argparse
from collections import Counter, defaultdict
import csv
import gzip
from io import StringIO
import json
from pathlib import Path
import subprocess
import tempfile

from collect import check_manifest, load, preserve, safe
from verify import (HERE, HISTORY, boundary, checksum_text, digest, equal, file_name, geometry, parse,
                    require, run, subset, towers)
import broad_reentry as broad
from replay import check_grid

COLUMNS = (
    "case", "variant", "k_sq", "r_inner", "r_outer", "execution_status", "observed_verdict",
    "canonical_grade", "runtime_override", "sample_check_status", "manifested_regenerated_count",
    "certificate_status", "early_exit", "active", "produced", "ingested", "columns_ingested",
    "external_wall_seconds", "engine_s", "dispatch_s", "composition_s", "peak_group_rss_bytes",
    "profile_sha256", "report_sha256", "sample_sha256", "path_sha256",
)


def table(records):
    stream = StringIO()
    writer = csv.DictWriter(stream, COLUMNS, extrasaction="ignore", lineterminator="\n")
    writer.writeheader()
    writer.writerows(records["rows"])
    return stream.getvalue().encode()


def project(root, out):
    archive = check_manifest(root)
    summary, manifest = load(root / "result.json"), load(root / "planned-manifest.json")
    source = load(root / "source.json")["commit"]
    subset(summary, mode="static-annulus")
    subset(manifest, bundle="runpod")
    equal([broad.row_id(r) for r in manifest["execution_order"]],
          [broad.row_id(r) for r in broad.load_runpod_manifest()["execution_order"]], "frozen rows")
    doc = dict(commit=source, gpu=summary["expected_gpu"], original_manifest_sha256=archive,
               execution=summary["status"], required_core_complete=summary["required_core_complete"],
               tests={}, rows=[])
    for f in sorted(root.glob("tests-k*.json")):
        doc["tests"][f.stem] = [{k: t[k] for k in ("name", "execution_status", "gpu_scope", "returncode",
                                                   "known_nonsquare_BZ_failure")} for t in load(f)]
    for spec, state in zip(manifest["execution_order"], summary["rows"], strict=True):
        subset(state, id=broad.row_id(spec))
        row = {k: state[k] for k in COLUMNS if k in state}
        row.update(case=spec["id"], variant=spec["variant"], k_sq=spec["k_sq"],
                   r_inner=spec["r_inner"], r_outer=spec["r_outer"])
        doc["rows"].append(row)
        if state["execution_status"] != "COMPLETED":
            continue
        home = root / "rows" / state["id"]
        p, report = load(home / "profile.json"), load(home / "report.json")
        equal(load(home / "row.json"), state, "row summary")
        cmd = broad.command(Path(p["command"][0]).parents[1], spec, manifest)
        broad.validate_profile(p, spec, cmd, source, manifest, doc["gpu"])
        passed = state["sample_check_status"] == "PASS"
        quota = state["sample_check_status"] == "REJECT_KNOWN_K26_QUOTA"
        grade = broad.canonical_check(spec, report, load(home / "postflight.process.json"), passed, quota, p)
        subset(state, canonical_grade=grade, observed_verdict=p["verdict"])
        row.update(**p["tiles"], early_exit=int(p["early_exit_taken"]),
                   runtime_override=int(p["bz"]["override_used"]), grid=p["hashes"]["grid"],
                   report_sha256=digest((home / "report.json").read_bytes()),
                   profile_sha256=digest((home / "profile.json").read_bytes()),
                   engine_s=p["timings_seconds"]["total"], dispatch_s=p["timings_seconds"]["cuda_k1_k5"],
                   composition_s=p["timings_seconds"]["compositor"], errors=report["errors"],
                   warnings=report["warnings"])
        if spec["variant"] == "audit":
            metadata = load(home / "samples.manifest.json")
            metadata["artifacts"] = {"tile_sample_path": "samples.tiles.jsonl"}
            raw = (home / "samples.tiles.jsonl").read_bytes()
            row.update(manifest=metadata, sample_sha256=digest(raw))
            if spec["k_sq"] != 36:
                preserve(out, raw, "samples")
            if spec.get("certificate"):
                row["path_sha256"] = digest((home / "span-cert.json").read_bytes())
    # A slash in the K26 checker message is part of the literal error.
    raw = (json.dumps(doc, indent=2, allow_nan=False) + "\n").encode()
    safe(raw.replace(b"quotas/class_counts", b"quotas and class counts"))
    (out / "records.json").write_bytes(raw)
    (out / "rows.csv").write_bytes(table(doc))
    (out / "SHA256SUMS").write_text(checksum_text(out))


def replay_audit(folder, build, row, spec):
    k, ri, ro = geometry(row)
    if k == 36:
        stem = f"k36-r{ri}-w{ro-ri}"
        path = HISTORY / "samples" / f"{stem}.jsonl.gz"
        if spec.get("certificate"):
            cert = HISTORY / "witnesses" / f"{stem}.json"
            equal(digest(cert.read_bytes()), row["path_sha256"], "historical path identity")
            require(run([build / "span_cert_check", cert]) == "span certificate PASS: points=10332",
                    "diagnostic path")
    else:
        path = folder / file_name(row["sample_sha256"], "samples")
    raw = gzip.decompress(path.read_bytes())
    equal(digest(raw), row["sample_sha256"], "sample hash")
    subset(row["manifest"], k_sq=k, r_inner=ri, r_outer=ro, seed=spec["sample_seed"], sample_count=512)
    observations = [parse(line) for line in raw.splitlines()]
    require(all(geometry(r) == (k, ri, ro) for r in observations), "wrong sample geometry")
    with tempfile.TemporaryDirectory() as tmp:
        manifest, samples = Path(tmp) / "manifest.json", Path(tmp) / "samples.tiles.jsonl"
        manifest.write_text(json.dumps(row["manifest"]))
        samples.write_bytes(raw)
        cmd = [build / "tile_sample_check", "--samples", samples]
        proc = subprocess.run([*cmd, "--manifest", manifest], capture_output=True, text=True)
        if row["sample_check_status"] == "REJECT_KNOWN_K26_QUOTA":
            require(k == 26 and proc.returncode == 1 and
                    proc.stderr.strip() == broad.load_runpod_manifest()["known_k26_quota_stderr"], "K26 quota")
            require(run(cmd) == "tile sample check PASS: checked=512", "K26 debug-only check")
            subset(row, manifested_regenerated_count=0)
            diag = {i for i, (lo, hi) in enumerate(towers(ri, ro)) if lo <= i <= hi}
            chosen = {s["tile"]["i"]: s["sample_class"] for s in observations if s["tile"]["i"] == s["tile"]["j"]}
            require(len(diag) == 63 and chosen.keys() == diag, "K26 diagonal coverage")
            equal({i: kind for i, kind in chosen.items() if kind != "diagonal"}, {2805: "geo_I"},
                  "K26 class overlap")
            subset(row["manifest"]["sample_plan"]["quota_status"]["diagonal"],
                   quota=85, emitted=62, population=63, population_exhausted=False)
        else:
            require(proc.returncode == 0 and proc.stdout.strip() ==
                    "tile sample check PASS: checked=512 manifest=checked", "diagnostic sample check")
            subset(row, sample_check_status="PASS", manifested_regenerated_count=512)


def verify(folder, build):
    equal((folder / "SHA256SUMS").read_text(), checksum_text(folder), "diagnostic checksums")
    doc = load(folder / "records.json")
    require(table(doc) == (folder / "rows.csv").read_bytes(), "diagnostic table mismatch")
    grids = defaultdict(list)
    grades = Counter()
    for spec, row in zip(broad.load_runpod_manifest()["execution_order"], doc["rows"], strict=True):
        key = geometry(spec)
        subset(row, case=spec["id"], variant=spec["variant"], k_sq=key[0], r_inner=key[1], r_outer=key[2])
        if row["execution_status"] != "COMPLETED":
            grades[row["execution_status"]] += 1
            continue
        subset(row, runtime_override=int(key[0] != 36), observed_verdict=spec["expected"])
        grade = row["canonical_grade"]
        if key[0] != 36 or spec["variant"] != "audit":
            require(grade == "REJECT" and row["errors"], "lost diagnostic rejection")
        else:
            require(grade == ("SPAN_PROOF_PASS" if spec.get("certificate") else "TILE_SAMPLE_AUDIT_PASS")
                    and not row["errors"], "wrong K36 diagnostic grade")
        grades[grade] += 1
        if spec["variant"] == "audit":
            replay_audit(folder, build, row, spec)
        grids[key].append(row)
    for key, rows in grids.items():
        boundary(*key)
        hashes = [{"hashes": {"grid_hash_schema": "tower_table_v1", "grid": r["grid"]}} for r in rows]
        check_grid(key, hashes, rows, False)
    equal(dict(grades), dict(SPAN_PROOF_PASS=1, TILE_SAMPLE_AUDIT_PASS=1, REJECT=9, SKIPPED_BUDGET=3,
                             BLOCKED_DEPENDENCY=2), "published RunPod matrix")
    print("Separate RunPod regression matrix", dict(grades))
    print("Saved grades retained. CPU checks cover grid, interval arithmetic, samples and any archived path.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, required=True)
    parser.add_argument("--folder", type=Path, default=HERE / "diagnostics")
    parser.add_argument("--collect", type=Path, help="unpacked broad_reentry.py RunPod archive")
    args = parser.parse_args()
    if args.collect:
        require(not args.folder.exists(), "choose a fresh diagnostic folder")
        with tempfile.TemporaryDirectory(dir=args.folder.parent) as td:
            out = Path(td) / "diagnostics"
            out.mkdir()
            project(args.collect, out)
            verify(out, args.build)
            out.rename(args.folder)
    else:
        verify(args.folder, args.build)


if __name__ == "__main__":
    main()
