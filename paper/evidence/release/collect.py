# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Checksum and storage helpers for measurements."""
from __future__ import annotations

import gzip
import re

from verify import digest, file_name, parse, require

FIELDS = (
    "schema_version", "build", "device", "bz", "radii", "region", "hashes", "chunk", "tiles",
    "telemetry_level", "stats_v2", "verdict", "early_exit_enabled", "early_exit_taken",
    "overflow_counters", "host_tileop_counters", "cuda_stage_timings_seconds", "timings_seconds",
)
PATHS = ("sample_manifest_path", "tile_sample_path", "span_cert_path")
PAYLOADS = ("samples.tiles.jsonl", "samples.manifest.json", "profile.json", "campaign.stdout.log")


def load(path):
    return parse(path.read_bytes())


def safe(raw):
    # No remote paths, addresses, provider IDs or authentication material in
    # published values. Input fields also pass through explicit projections.
    require(not re.search(rb'[/\\]|@|\b[0-9]+(?:\.[0-9]+){3}\b|password|api[_-]?key|token|uuid',
                          raw, re.I), "unexpected path or private metadata")


def preserve(folder, raw, kind):
    safe(raw)
    key = digest(raw)
    path = folder / file_name(key, kind)
    if not path.exists():
        with path.open("xb") as fh, gzip.GzipFile(filename="", fileobj=fh, mode="wb", mtime=0) as out:
            out.write(raw)
    return key


def check_manifest(root):
    files = {}
    for line in (root / "SHA256SUMS").read_text().splitlines():
        value, name = line.split("  ", 1)
        require(name not in files, "duplicate checksum")
        files[name] = value
    actual = {}
    for path in root.rglob("*"):
        require(not path.is_symlink(), "unexpected symlink")
        if path.is_file() and path != root / "SHA256SUMS":
            actual[path.relative_to(root).as_posix()] = digest(path.read_bytes())
    require(actual == files, "input checksum or file set mismatch")
    return digest((root / "SHA256SUMS").read_bytes())
