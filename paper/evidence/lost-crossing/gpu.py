#!/usr/bin/env python3
"""Repeat the 48..450 failure and the 100..478 control. CUDA is optional.

For a fresh capture use two K=36 Release builds at the specified commits.
Otherwise check the compact observations with just the CPU verifiers.
"""
from __future__ import annotations

from argparse import ArgumentParser
from hashlib import sha256
import json
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
OLD = "b44a78984a5035bac3587dbc26d32e0bb7a47005"
FIX = "319801eebcd2d0011def8d2e488d8df8ab8ea8da"
CASES = {48: (450, 8948, 56712), 99: (478, 9565, 59296), 100: (478, 9556, 59237)}
KEYS = [(version, r) for version in ("before", "after") for r in CASES]


def require(ok, message):
    if not ok:
        raise ValueError(message)


def match(obj, **fields):
    for k, v in fields.items():
        require(type(obj[k]) is type(v) and obj[k] == v, f"{k} expected {v}")


def file_hash(path):
    return sha256(path.read_bytes()).hexdigest()


def run(binary, args, code=0):
    job = subprocess.run([str(binary), *map(str, args)], capture_output=True,
                         text=True, timeout=90)
    if code is not None and job.returncode != code:
        raise ValueError(f"{binary.name} returned {job.returncode}. {job.stderr[-500:]}")
    return job


def radii(r):
    return dict(k_sq=36, r_inner=r, r_outer=CASES[r][0])


def geometry(r):
    return ["--k-sq", "36", "--r-inner", str(r), "--r-outer", str(CASES[r][0])]


def trial(binary, version, r):
    ident = OLD if version == "before" else FIX
    refusal = version == "after" and r < 100
    result = dict(build=ident, binary_sha256=file_hash(binary), **radii(r))
    with TemporaryDirectory() as tmp:
        root = Path(tmp)
        samples = root / "tiles.jsonl"
        profile = root / "profile.json"
        manifest = root / "manifest.json"
        args = [*geometry(r), "--region", "full-octant", "--exact-integer-bz",
                "--no-early-exit", "--telemetry", "audit", "--chunk-size", "64",
                "--sample-seed", "36", "--tile-sample-count", "512",
                "--tile-sample-out", str(samples), "--sample-manifest", str(manifest),
                "--profile", str(profile)]
        job = run(binary, args, 2 if refusal else 0)
        result["status"] = job.returncode
        if refusal:
            require("CUDA sieve requires R_inner >= 100" in job.stderr, "wrong refusal")
            require(not any(p.exists() for p in [samples, profile, manifest]), "partial result")
            result["outcome"] = "refused"
        else:
            doc = json.loads(profile.read_text())
            match(doc, region="full-octant", command=[str(binary), *args],
                  early_exit_enabled=False, early_exit_taken=False, telemetry_level="audit")
            match(doc["build"], commit=ident)
            match(doc["radii"], **radii(r), width=CASES[r][0]-r)
            match(doc["tiles"], active=4, produced=4, ingested=4, columns_ingested=2)
            match(doc["bz"], checked=True, clean=True, override_used=False,
                  bad_norm_count=0, method="exact-integer-bz")
            match(doc["host_tileop_counters"], emitted_overflow_bit_count=0)
            counters = doc["overflow_counters"]
            require(len(counters) == 4 and all(type(x) is int and x == 0
                                                for x in counters.values()), "overflow")
            match(json.loads(manifest.read_text()), sample_count=4, **radii(r))
            result.update(profile_sha256=file_hash(profile), outcome=doc["verdict"],
                          device=doc["device"]["name"],
                          samples=[json.loads(s) for s in samples.read_text().splitlines()])
    return result


def check(checks, records):
    require(len(records) == len(KEYS), "run count")
    devices = set()
    builds = {}
    for (version, r), row in zip(KEYS, records):
        after = version == "after"
        match(row, **radii(r), build=FIX if after else OLD)
        binary = row["binary_sha256"]
        require(len(bytes.fromhex(binary)) == 32 and
                builds.setdefault(version, binary) == binary, "binary")
        if after and r < 100:
            match(row, status=2, outcome="refused")
            require("samples" not in row, "samples after refusal")
            print(version, r, "refused")
            continue
        verdict = "MOAT" if r == 48 else "SPANNING"
        match(row, status=0, outcome=verdict)
        devices.add(row["device"])
        require(len(bytes.fromhex(row["profile_sha256"])) == 32, "profile hash")
        samples = row["samples"]
        require(len(samples) == 4 and {(s["tile"]["i"], s["tile"]["j"])
                                      for s in samples} == {(0,0),(0,1),(1,0),(1,1)}, "coverage")
        for s in samples:
            match(s, region="full-octant", **radii(r))
            match(s["tileop"], tile_flags=0)
        if r == 48:
            require(all(not any(s["tileop"]["inner_flags"]) for s in samples),
                    "sieved start survived")
        upper, count, edges = CASES[r]
        cpu = run(checks / "exact_global_uf", [*geometry(r), "--expect", "SPANNING"])
        match(json.loads(cpu.stdout), **radii(r), tool="exact_global_uf",
              prime_count=count, edge_count=edges, component_count=1, verdict="SPANNING")
        with TemporaryDirectory() as tmp:
            filename = Path(tmp) / "samples.jsonl"
            filename.write_text("".join(json.dumps(s) + "\n" for s in samples))
            job = run(checks / "tile_sample_check", ["--samples", filename], code=None)
            if job.returncode == 0:
                require("tile sample check PASS: checked=4" in job.stdout, "missing checks")
                detail = "all four reports agree"
                require(r != 48, "the verifier missed the lost crossing")
            else:
                require(job.returncode == 1 and "mismatch" in job.stderr and
                        "tile (0,0)" in job.stderr and r < 100, job.stderr)
                detail = "the verifier rejects tile (0,0)"
        print(f"{version} {r}..{upper} CPU SPANNING, GPU {verdict}, {detail}")
    require(len(devices) == 1 and builds["before"] != builds["after"], "build pairing")
    require(records[2]["samples"] == records[5]["samples"], "changed control")


if __name__ == "__main__":
    p = ArgumentParser(description=__doc__)
    p.add_argument("--checks", type=Path, help="build of verification/", required=True)
    p.add_argument("--before", type=Path)
    p.add_argument("--after", type=Path)
    p.add_argument("--out", type=Path, help="new file for a fresh GPU run")
    p.add_argument("--input", type=Path, default=HERE / "observations.json")
    args = p.parse_args()
    if args.before or args.after or args.out:
        require(args.before and args.after and args.out, "provide --before, --after, --out together")
        require(not args.out.exists(), "choose a new output file")
        data = [trial((args.before if v == "before" else args.after).resolve(), v, r)
                for v, r in KEYS]
        with args.out.open("x") as stream:
            json.dump(data, stream, indent=2, sort_keys=True)
            stream.write("\n")
    else:
        data = json.loads(args.input.read_text())
    check(args.checks.resolve(), data)
