"""Check the provenance of whole sweeps and ordered, disjoint partial sweeps."""
from __future__ import annotations

from pathlib import Path
import struct
import subprocess

from records import (
    CUTOFF, MAXIMUM, MOD, ORIGINAL, SHARED, Case, check_machine, check_record, check_timing,
    checksums, digest, exact, fingerprint, original_bytes, parse, read_timing, require,
)

SCHEMA = "direct-annulus-execution-v1"


def single_run(record: bytes, log: bytes, machine: dict, source: str) -> dict:
    check_machine(machine)
    return {
        "source_sha256": source,
        "record_sha256": digest(record),
        "log_sha256": digest(log),
        "host": machine,
        "resources": read_timing(log, parse(record), machine),
    }


def check_run(row: dict, obj: dict, k: int) -> None:
    exact(sorted(row), sorted(("source_sha256", "record_sha256", "log_sha256",
                               "host", "resources")), "execution keys")
    check_machine(row["host"])
    check_timing(row["resources"], obj, row["host"])
    require(row["source_sha256"] in ({SHARED, ORIGINAL} if k == 36 else {SHARED}),
            "unrecognized executable source")
    exact(row["record_sha256"], digest(original_bytes(obj)), "raw JSON digest")
    fingerprint(row["log_sha256"])


def header(case: Case, first: int, stop: int, receipt: bytes, obj: dict) -> None:
    """Bind the receipt header, all counters and maximum to the corresponding JSON."""
    require(260 <= len(receipt) <= 64*1024**2, "invalid receipt length")
    exact(receipt[:72].hex(), (b"GMSEAM01"+SHARED.encode()).hex(), "receipt identity")
    exact(digest(receipt[:-32]), receipt[-32:].hex(), "receipt checksum")
    exact(struct.unpack_from("<6I", receipt, 72),
          (case.k, case.inner, case.outer, CUTOFF, first, stop), "receipt parameters")
    exact(struct.unpack_from("<11Q", receipt, 96), (
        obj["lattice_sites"], obj["odd_offaxis_sites"], obj["fermat_tests"], obj["axis_primes"],
        obj["diagonal_primes"], obj["vertices"], obj["inner_sites"], obj["outer_sites"],
        obj["edges"], obj["vertices"]-obj["components"], obj["mixed_moment_mod2_64"],
    ), "receipt aggregate")
    exact(int.from_bytes(receipt[184:200], "little"), obj["sum_x"], "receipt x sum")
    exact(int.from_bytes(receipt[200:216], "little"), obj["sum_y"], "receipt y sum")
    exact(struct.unpack_from("<II", receipt, 216), obj["farthest"] or [0, 0], "receipt maximum")


def read_part(folder: Path, key: str, host: dict, case: Case, bounds: tuple[int, int]) -> dict:
    names = [f"{key}.{suffix}" for suffix in ("json", "seam", "log")]
    hashes = checksums(folder/f"{key}.sha256")
    exact(sorted(hashes), sorted(names), "chunk files")
    for name in names:
        p = folder/name
        require(p.is_file() and not p.is_symlink() and p.stat().st_size <= 64*1024**2,
                f"missing or oversized {name}")
    record, receipt, log = ((folder/name).read_bytes() for name in names)
    for name, data in zip(names, (record, receipt, log)):
        exact(digest(data), hashes[name], name)
    obj = parse(record)
    header(case, *bounds, receipt, obj)
    return {"index": int(key), "record": obj, "receipt_sha256": digest(receipt),
            "run": single_run(record, log, host, SHARED)}


def verify_execution(name: str, case: Case, record: bytes, manifest: dict, geo: Path) -> None:
    obj = parse(record)
    check_record(obj, case, geo)
    common = {"schema": SCHEMA, "case": name, "record_sha256": digest(record)}
    exact({k: manifest[k] for k in common}, common, "execution identity")
    if manifest["mode"] == "single":
        require(set(manifest) == set(common) | {"mode", "runs"}, "single execution fields")
        rows = manifest["runs"]
        require(type(rows) is list and len(rows) > 0, "missing whole sweep")
        identities = set()
        for run in rows:
            check_run(run, obj, case.k)
            exact(run["record_sha256"], digest(record), "whole-run output digest")
            ident = (run["host"]["machine"], run["log_sha256"])
            require(ident not in identities, "duplicate whole run")
            identities.add(ident)
        return

    require(manifest["mode"] == "chunks" and
            set(manifest) == set(common) | {"mode", "pieces", "seam_edges", "seam_unions"},
            "chunk execution fields")
    parts = manifest["pieces"]
    require(type(parts) is list and 2 <= len(parts) <= 4096, "invalid partition count")
    for index, part in enumerate(parts):
        require(set(part) == {"index", "receipt_sha256", "record", "run"}, "chunk fields")
        exact(part["index"], index, "ordered index")
        fingerprint(part["receipt_sha256"])
        check_record(part["record"], case, geo, case.interval(index, len(parts)))
        check_run(part["run"], part["record"], case.k)
        exact(part["run"]["source_sha256"], SHARED, "chunk source")
    for field in ("receipt_sha256", "record_sha256"):
        keys = [p[field] if field in p else p["run"][field] for p in parts]
        require(len(set(keys)) == len(keys), f"duplicate chunk {field}")
    for field in ("lattice_sites", "odd_offaxis_sites", "fermat_tests", "axis_primes",
                  "diagonal_primes", "vertices", "inner_sites", "outer_sites", "sum_x", "sum_y"):
        exact(sum(p["record"][field] for p in parts), obj[field], f"combined {field}")
    exact(sum(p["record"]["mixed_moment_mod2_64"] for p in parts) % MOD,
          obj["mixed_moment_mod2_64"], "combined mixed moment")
    edges = obj["edges"] - sum(p["record"]["edges"] for p in parts)
    unions = sum(p["record"]["components"] for p in parts) - obj["components"]
    require(0 <= unions <= edges, "invalid cross-cut edge accounting")
    exact(manifest["seam_edges"], edges, "cross-cut edge count")
    exact(manifest["seam_unions"], unions, "cross-cut union count")
    for p in parts:
        local = p["record"]
        require(obj[MAXIMUM] >= local[MAXIMUM], "merge lost a local maximum")
        if local[MAXIMUM] == obj[MAXIMUM] and local["farthest"]:
            require(obj["farthest"] <= local["farthest"], "maximum tie break changed")


def collect(folder: Path, name: str, case: Case, count: int,
            binary: Path, geo: Path) -> tuple[bytes, dict]:
    """Validate private artifacts and regenerate the public aggregate by C++ seam merge."""
    require(2 <= count <= 4096, "invalid chunk count")
    keys = [f"{i:03d}" for i in range(count)]
    actual = sorted(p.stem for p in folder.glob("*.seam"))
    exact(actual, sorted(keys), "chunk filenames")
    if (folder/"machines.json").is_file():
        hosts = parse((folder/"machines.json").read_bytes())
        exact(sorted(hosts), sorted(keys), "machine map")
    else:
        hosts = {k: parse((folder/f"{k}.machine.json").read_bytes()) for k in keys}

    parts, args = [], [str(binary), *case.args()]
    for index, key in enumerate(keys):
        row = read_part(folder, key, hosts[key], case, case.interval(index, count))
        parts.append(row)
        args += ["--merge", str(folder/f"{key}.seam")]
    # The reader also regenerates all twelve exterior columns, validates the
    # label constraints, and independently counts the sites in each interval.
    final = subprocess.check_output(args)
    obj = parse(final)
    manifest = {
        "schema": SCHEMA, "case": name, "mode": "chunks", "record_sha256": digest(final),
        "pieces": parts,
        "seam_edges": obj["edges"]-sum(p["record"]["edges"] for p in parts),
        "seam_unions": sum(p["record"]["components"] for p in parts)-obj["components"],
    }
    verify_execution(name, case, final, manifest, geo)
    return final, manifest
