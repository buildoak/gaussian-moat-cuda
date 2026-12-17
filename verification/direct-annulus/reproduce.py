# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Run a complete direct sweep, produce disjoint chunks, or validate and merge them."""
from __future__ import annotations

import argparse
from datetime import datetime, timezone
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

from records import (
    CASES, EVIDENCE, HERE, ORIGINAL, SHARED, build, check_machine, check_record, compile_one,
    digest, exact, parse, require,
)
from receipts import SCHEMA, collect, single_run, verify_execution


def encode(obj: dict) -> bytes:
    return (json.dumps(obj, indent=2, allow_nan=False) + "\n").encode()


def create(path: Path, data: bytes) -> None:
    with path.open("xb") as f:
        f.write(data)


def timestamp() -> str:
    return datetime.now(timezone.utc).isoformat(timespec="seconds").replace("+00:00", "Z")


def execute(binary: Path, args: list[str], log: Path, machine: dict) -> tuple[bytes, dict]:
    host = dict(machine)
    host["started_utc"] = timestamp()
    with log.open("xb") as f:
        output = subprocess.check_output([str(binary), *args], stderr=f)
    host["finished_utc"] = timestamp()
    return output, host


def parse_args() -> argparse.Namespace:
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--case", choices=sorted(CASES), required=True)
    p.add_argument("--mode", choices=["single", "chunks", "merge"], required=True)
    p.add_argument("--out", required=True, type=Path)
    p.add_argument("--jobs", type=int, default=1)
    p.add_argument("--slab", type=int, default=64)
    p.add_argument("--machine", default="local")
    p.add_argument("--original-k36", action="store_true", help="reconstruct the initial K36 source")
    p.add_argument("--chunks", type=int, default=64)
    p.add_argument("--chunk", type=int, action="append", help="zero-based chunk, repeatable")
    p.add_argument("--all-chunks", action="store_true")
    p.add_argument("--merge-dir", type=Path)
    flags = p.parse_args()
    if flags.original_k36 and (flags.mode != "single" or CASES[flags.case].k != 36):
        p.error("--original-k36 is only for a single K36 sweep")
    if flags.mode == "chunks":
        if bool(flags.chunk) == flags.all_chunks:
            p.error("use either --all-chunks or one or more --chunk values")
    elif flags.chunk or flags.all_chunks:
        p.error("chunk selection requires --mode chunks")
    if (flags.mode == "merge") != (flags.merge_dir is not None):
        p.error("--merge-dir is required only for --mode merge")
    if not 2 <= flags.chunks <= 4096:
        p.error("--chunks must be between 2 and 4096")
    return flags


def run(opt: argparse.Namespace, temp: Path) -> None:
    name, out = opt.case, opt.out
    case = CASES[name]
    host = {"machine": opt.machine, "jobs": opt.jobs, "slab": opt.slab}
    check_machine(host)
    out.mkdir(parents=True, exist_ok=True)
    result_path = out/f"{name}.json"
    manifest_path = out/f"{name}.manifest.json"
    if opt.mode != "chunks":
        require(not result_path.exists() and not manifest_path.exists(), "output already exists")
    binary = build(temp, case.k, opt.original_k36)
    geo = compile_one(HERE/"geometry.cpp", temp/"geometry")
    host["binary_sha256"] = digest(binary.read_bytes())
    host["compiler"] = subprocess.check_output(
        [os.environ.get("CXX", "c++"), "--version"], text=True).splitlines()[0]
    args = case.args() + ["--jobs", str(opt.jobs), "--slab", str(opt.slab), "--progress", "8192"]

    if opt.mode == "chunks":
        selected = list(range(opt.chunks)) if opt.all_chunks else opt.chunk
        require(len(set(selected)) == len(selected), "duplicate chunk requested")
        for i in selected:
            a, b = case.interval(i, opt.chunks)
            require(b-a >= 6, "chunk has fewer than six columns")
            key = f"{i:03d}"
            require(not any(out.glob(f"{key}.*")), f"existing output for chunk {key}")
        for i in selected:
            key = f"{i:03d}"
            seam = out/f"{key}.seam"
            log = out/f"{key}.log"
            piece = args + ["--chunks", str(opt.chunks), "--chunk", str(i), "--save", str(seam)]
            data, run_host = execute(binary, piece, log, host)
            check_record(parse(data), case, geo, case.interval(i, opt.chunks))
            create(out/f"{key}.json", data)
            create(out/f"{key}.machine.json", encode(run_host))
            hashes = "".join(f"{digest((out/file).read_bytes())}  {file}\n" for file in
                             (seam.name, f"{key}.json", log.name))
            create(out/f"{key}.sha256", hashes.encode())
            print(f"chunk {i} complete, {digest(data)}", flush=True)
        return

    if opt.mode == "single":
        log = out/f"{name}.log"
        data, run_host = execute(binary, args, log, host)
        source = ORIGINAL if opt.original_k36 else SHARED
        manifest = {
            "schema": SCHEMA, "case": name, "mode": "single", "record_sha256": digest(data),
            "runs": [single_run(data, log.read_bytes(), run_host, source)],
        }
        verify_execution(name, case, data, manifest, geo)
    else:
        data, manifest = collect(opt.merge_dir, name, case, opt.chunks, binary, geo)
    create(result_path, data)
    create(manifest_path, encode(manifest))
    previous = EVIDENCE/f"{name}.json"
    if previous.exists():
        exact(digest(data), digest(previous.read_bytes()), "published output")
    print(f"{result_path} {digest(data)} {parse(data)['result']}")


if __name__ == "__main__":
    try:
        with tempfile.TemporaryDirectory() as tmp:
            run(parse_args(), Path(tmp))
    except (OSError, ValueError, KeyError, TypeError, subprocess.CalledProcessError) as exc:
        sys.exit(f"run rejected: {exc}")
