#!/usr/bin/env python3
"""Build a browser-previewable catalog of located UB/static-annulus source rows."""

from __future__ import annotations

import csv
import json
import re
from pathlib import Path


REPO_ROOT = Path(__file__).resolve().parents[1]
LOCAL_RESULTS = REPO_ROOT / "results"
RESEARCH_ASSETS = Path(
    "/Users/otonashi/thinking/pratchett-os/data/pratchett-os/research-assets/gaussian-moat-cuda"
)
VAST = Path("/Users/otonashi/thinking/pratchett-os/data/vast")
OUT = REPO_ROOT / "reference" / "ub-static-annulus-raw-run-catalog.tsv"

OUT_COLUMNS = [
    "row_kind",
    "source_scope",
    "snapshot_duplicate",
    "source_path",
    "source_line",
    "k",
    "label",
    "r_inner",
    "width",
    "r_outer",
    "verdict",
    "status",
    "expected",
    "role",
    "stage",
    "run_rc",
    "bz_rc",
    "sample_check_rc",
    "sample_checked",
    "overflow_total",
    "total_s",
    "commit",
    "raw_payload",
]


def is_snapshot_duplicate(path: Path) -> str:
    return "yes" if "final-runs-snapshot" in str(path) else "no"


def rel(path: Path) -> str:
    for root in (REPO_ROOT, Path("/Users/otonashi/thinking")):
        try:
            return str(path.relative_to(root))
        except ValueError:
            pass
    return str(path)


def source_scope(path: Path) -> str:
    try:
        path.relative_to(REPO_ROOT)
        return "repo"
    except ValueError:
        pass
    try:
        path.relative_to(RESEARCH_ASSETS)
        return "research_assets"
    except ValueError:
        pass
    try:
        path.relative_to(VAST)
        return "vast"
    except ValueError:
        return "external"


def infer_k(path: Path, row: dict[str, str]) -> str:
    for key in ("k", "K", "k_sq", "K_sq", "k2", "K2"):
        value = row.get(key, "")
        if value:
            return normalize_k(value)
    text = " ".join([str(path), row.get("label", ""), row.get("name", ""), row.get("id", "")])
    found = re.findall(r"(?:^|[^a-zA-Z0-9])k(\d{2})(?:[^0-9]|$)", text, flags=re.IGNORECASE)
    return normalize_k(found[0]) if found else ""


def normalize_k(value: str) -> str:
    value = str(value).strip()
    if value.startswith("K"):
        value = value[1:]
    if value.startswith("k"):
        value = value[1:]
    return value


def first(row: dict[str, str], *keys: str) -> str:
    for key in keys:
        value = row.get(key)
        if value not in (None, ""):
            return str(value)
    return ""


def row_kind(path: Path) -> str:
    name = path.name
    if name == "summary.tsv":
        return "executed_summary"
    if name == "run-index.tsv":
        return "legacy_run_index"
    if name == "run-matrix.tsv":
        return "plan_or_matrix"
    if name == "selected_audits.tsv":
        return "audit_selection"
    if name == "sweep_rows.normalized.jsonl":
        return "postflight_normalized"
    return "other"


def normalize_record(path: Path, line_no: int, row: dict[str, str]) -> dict[str, str]:
    return {
        "row_kind": row_kind(path),
        "source_scope": source_scope(path),
        "snapshot_duplicate": is_snapshot_duplicate(path),
        "source_path": rel(path),
        "source_line": str(line_no),
        "k": infer_k(path, row),
        "label": first(row, "label", "name", "id", "run_id"),
        "r_inner": first(row, "r_inner", "nominal_r_inner", "R_inner", "ri"),
        "width": first(row, "width", "W", "w"),
        "r_outer": first(row, "r_outer", "R_outer", "ro"),
        "verdict": first(row, "verdict", "status_verdict", "result"),
        "status": first(row, "status", "postflight_status", "proof_status"),
        "expected": first(row, "expected"),
        "role": first(row, "role"),
        "stage": first(row, "stage", "phase"),
        "run_rc": first(row, "run_rc", "rc"),
        "bz_rc": first(row, "bz_rc"),
        "sample_check_rc": first(row, "sample_check_rc"),
        "sample_checked": first(row, "sample_checked", "sample_count"),
        "overflow_total": first(row, "overflow_total", "overflow"),
        "total_s": first(row, "total_s", "elapsed_s", "runtime_s"),
        "commit": first(row, "commit", "git_commit", "code_commit", "profile_commit"),
        "raw_payload": json.dumps(row, sort_keys=True, separators=(",", ":")),
    }


def read_tsv(path: Path) -> list[dict[str, str]]:
    rows: list[dict[str, str]] = []
    with path.open(newline="") as fh:
        reader = csv.DictReader(fh, delimiter="\t")
        for line_no, row in enumerate(reader, start=2):
            rows.append(normalize_record(path, line_no, {k: v or "" for k, v in row.items()}))
    return rows


def read_jsonl(path: Path) -> list[dict[str, str]]:
    rows: list[dict[str, str]] = []
    with path.open() as fh:
        for line_no, line in enumerate(fh, start=1):
            if not line.strip():
                continue
            obj = json.loads(line)
            flat = {str(k): json.dumps(v, sort_keys=True) if isinstance(v, (dict, list)) else str(v) for k, v in obj.items()}
            rows.append(normalize_record(path, line_no, flat))
    return rows


def discover() -> list[Path]:
    paths: list[Path] = []
    for root in (LOCAL_RESULTS, RESEARCH_ASSETS, VAST):
        if not root.exists():
            continue
        for pattern in ("summary.tsv", "run-index.tsv", "run-matrix.tsv", "selected_audits.tsv"):
            paths.extend(root.rglob(pattern))
        paths.extend(root.rglob("sweep_rows.normalized.jsonl"))
    return sorted(set(paths))


def main() -> None:
    rows: list[dict[str, str]] = []
    for path in discover():
        if path.name == "sweep_rows.normalized.jsonl":
            rows.extend(read_jsonl(path))
        else:
            rows.extend(read_tsv(path))

    OUT.parent.mkdir(parents=True, exist_ok=True)
    with OUT.open("w", newline="") as fh:
        writer = csv.DictWriter(fh, delimiter="\t", fieldnames=OUT_COLUMNS, lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)

    by_kind: dict[str, int] = {}
    primary_by_kind: dict[str, int] = {}
    for row in rows:
        by_kind[row["row_kind"]] = by_kind.get(row["row_kind"], 0) + 1
        if row["snapshot_duplicate"] == "no":
            primary_by_kind[row["row_kind"]] = primary_by_kind.get(row["row_kind"], 0) + 1

    print(f"wrote {OUT}")
    print(f"rows_total={len(rows)}")
    print(f"rows_primary_no_snapshot={sum(primary_by_kind.values())}")
    print("by_kind=" + json.dumps(dict(sorted(by_kind.items())), sort_keys=True))
    print("primary_by_kind=" + json.dumps(dict(sorted(primary_by_kind.items())), sort_keys=True))


if __name__ == "__main__":
    main()
