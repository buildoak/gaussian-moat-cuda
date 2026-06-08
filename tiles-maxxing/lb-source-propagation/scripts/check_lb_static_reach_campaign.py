#!/usr/bin/env python3
"""Check a local LB static-reach campaign artifact bundle.

This is a Wave 0 acceptance harness for detector-continuation evidence only.
It deliberately keeps accepted bundles at DIAGNOSTIC_NON_CLAIM.
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path
import re
import sys
from typing import Any


NON_CLAIM = "DIAGNOSTIC_NON_CLAIM"
ACCEPTED_FINAL_STATUSES = {
    "CUDA_STATIC_REACH_EQUIVALENCE_CAMPAIGN_PASS",
    "LB_STATIC_REACH_CAMPAIGN_ACCEPTED_DIAGNOSTIC_NON_CLAIM",
}
ACCEPTED_SUMMARY_SCHEMAS = {
    "cuda_static_reach_equivalence_campaign_summary_v1",
    "lb_static_reach_campaign_summary_v1",
}
CLAIM_PASS_RE = re.compile(r"SOURCE_DEAD_CERT_PASS|MOAT_PROOF_PASS|SPAN_PROOF_PASS")
CASE_SUFFIXES = (
    ".argv.txt",
    ".stdout.json",
    ".stderr.log",
    ".time.txt",
    ".exit_code.txt",
)
ALLOWED_RSS_SCOPES = {
    "whole_equivalence_process",
    "whole_stitched_only_process",
}
REQUIRED_PAYLOAD_FIELDS = {
    "schema": "cuda_static_reach_equivalence_v1",
    "phase0_schema": "cuda_static_reach_equivalence_phase0_telemetry_v1",
    "runner_id": "cuda_static_reach_equivalence_v1",
}
REQUIRED_CASE_CONTRACTS = {
    "phase0_r60000000_w8192_split4096_full_static": {
        "r_start": 60000000,
        "r_final": 60008192,
        "microband_width": 4096,
        "static_reach_resident_width": 4096,
        "status": "CUDA_STATIC_REACH_EQUIVALENCE_PASS",
        "comparator_enabled": True,
        "full_static_enabled": True,
        "rss_scope": "whole_equivalence_process",
    },
    "phase0_r60000000_w8192_split4096_stitched_only": {
        "r_start": 60000000,
        "r_final": 60008192,
        "microband_width": 4096,
        "static_reach_resident_width": 4096,
        "status": "CUDA_STATIC_REACH_STITCHED_TELEMETRY_PASS",
        "comparator_enabled": False,
        "full_static_enabled": False,
        "rss_scope": "whole_stitched_only_process",
    },
    "phase0_r60000000_w32768_split8192_stitched_only": {
        "r_start": 60000000,
        "r_final": 60032768,
        "microband_width": 8192,
        "static_reach_resident_width": 4096,
        "status": "CUDA_STATIC_REACH_STITCHED_TELEMETRY_PASS",
        "comparator_enabled": False,
        "full_static_enabled": False,
        "rss_scope": "whole_stitched_only_process",
    },
}
OPTIONAL_CASE_CONTRACTS = {
    "phase0_r80000000_w32768_split8192_stitched_only": {
        "r_start": 80000000,
        "r_final": 80032768,
        "microband_width": 8192,
        "static_reach_resident_width": 4096,
        "status": "CUDA_STATIC_REACH_STITCHED_TELEMETRY_PASS",
        "comparator_enabled": False,
        "full_static_enabled": False,
        "rss_scope": "whole_stitched_only_process",
    },
    "phase0_r60000000_w32768_split8192_full_static": {
        "r_start": 60000000,
        "r_final": 60032768,
        "microband_width": 8192,
        "static_reach_resident_width": 4096,
        "status": "CUDA_STATIC_REACH_EQUIVALENCE_PASS",
        "comparator_enabled": True,
        "full_static_enabled": True,
        "rss_scope": "whole_equivalence_process",
    },
    "phase0_r80000000_w32768_split8192_full_static": {
        "r_start": 80000000,
        "r_final": 80032768,
        "microband_width": 8192,
        "static_reach_resident_width": 4096,
        "status": "CUDA_STATIC_REACH_EQUIVALENCE_PASS",
        "comparator_enabled": True,
        "full_static_enabled": True,
        "rss_scope": "whole_equivalence_process",
    },
}
CASE_CONTRACTS = {**REQUIRED_CASE_CONTRACTS, **OPTIONAL_CASE_CONTRACTS}
REQUIRED_SPLIT_TELEMETRY_FIELDS = (
    "incoming_validation_view",
    "tileop_decode_index",
    "atom_insertion_index",
    "union_operations",
    "frontier_compaction",
    "retirement_shadow_checks",
    "compact_output_construction",
)


def read_text(path: Path) -> str:
    return path.read_text(encoding="utf-8", errors="replace")


def load_json(path: Path, issues: list[str], label: str) -> Any:
    try:
        return json.loads(read_text(path))
    except OSError as exc:
        issues.append(f"missing {label}: {path}")
    except json.JSONDecodeError as exc:
        issues.append(f"malformed {label}: {path}:{exc.lineno}:{exc.colno}: {exc.msg}")
    return None


def load_jsonl(path: Path, issues: list[str]) -> list[dict[str, Any]]:
    rows: list[dict[str, Any]] = []
    if not path.exists():
        issues.append(f"missing cases.jsonl: {path}")
        return rows
    for line_no, line in enumerate(read_text(path).splitlines(), start=1):
        if not line.strip():
            continue
        try:
            row = json.loads(line)
        except json.JSONDecodeError as exc:
            issues.append(f"malformed cases.jsonl row {line_no}: {exc}")
            continue
        if not isinstance(row, dict):
            issues.append(f"malformed cases.jsonl row {line_no}: row is not an object")
            continue
        rows.append(row)
    if not rows:
        issues.append("cases.jsonl has no campaign cases")
    return rows


def parse_kv_file(path: Path) -> dict[str, str]:
    values: dict[str, str] = {}
    if not path.exists():
        return values
    for line in read_text(path).splitlines():
        if "=" not in line:
            continue
        key, value = line.split("=", 1)
        values[key.strip()] = value.strip()
    return values


def require_file(path: Path, issues: list[str], label: str) -> bool:
    if path.is_file():
        return True
    issues.append(f"missing {label}: {path}")
    return False


def require_nonempty_file(path: Path, issues: list[str], label: str) -> bool:
    if not require_file(path, issues, label):
        return False
    if not read_text(path).strip():
        issues.append(f"empty {label}: {path}")
        return False
    return True


def artifact_path(root: Path, rel: str, issues: list[str], label: str) -> Path | None:
    raw = Path(rel)
    if raw.is_absolute() or ".." in raw.parts:
        issues.append(f"{label} path escapes artifact root: {rel!r}")
        return None
    path = root / raw
    try:
        path.resolve().relative_to(root.resolve())
    except ValueError:
        issues.append(f"{label} path escapes artifact root: {rel!r}")
        return None
    return path


def case_label_from_artifact(path: Path) -> str | None:
    name = path.name
    for suffix in CASE_SUFFIXES:
        if name.endswith(suffix):
            return name[: -len(suffix)]
    return None


def boolish_true(value: Any) -> bool:
    return value is True or value == "true" or value == "True" or value == 1


def int_value(value: Any) -> int | None:
    if isinstance(value, bool):
        return None
    if isinstance(value, int):
        return value
    if isinstance(value, str):
        try:
            return int(value)
        except ValueError:
            return None
    return None


def require_non_claim(
    value: Any,
    issues: list[str],
    label: str,
    allow_runtime_budget: bool = False,
) -> None:
    allowed = {NON_CLAIM}
    if allow_runtime_budget:
        allowed.add("RUNTIME_BUDGET_DIAGNOSTIC_NON_CLAIM")
    if value not in allowed:
        issues.append(f"proof-status drift in {label}: {value!r}")


def check_zero_counter(payload: dict[str, Any], key: str, issues: list[str], label: str) -> None:
    value = int_value(payload.get(key))
    if value is None:
        issues.append(f"missing or non-integer {key} in {label}")
    elif value != 0:
        issues.append(f"nonzero {key} in {label}: {value}")


def check_overflow_counters(payload: dict[str, Any], issues: list[str], label: str) -> None:
    counters = payload.get("overflow_counters")
    if not isinstance(counters, dict) or not counters:
        issues.append(f"missing overflow_counters in {label}")
        return
    for name, raw in sorted(counters.items()):
        value = int_value(raw)
        if value is None:
            issues.append(f"non-integer overflow counter {name} in {label}: {raw!r}")
        elif value != 0:
            issues.append(f"nonzero overflow counter {name} in {label}: {value}")


def check_rss(payload: dict[str, Any], issues: list[str], label: str) -> None:
    scope = payload.get("rss_scope")
    semantics = payload.get("rss_peak_semantics")
    if scope not in ALLOWED_RSS_SCOPES:
        issues.append(f"ambiguous RSS scope in {label}: {scope!r}")
    if semantics != "process_lifetime_ru_maxrss":
        issues.append(f"ambiguous RSS peak semantics in {label}: {semantics!r}")
    peak = int_value(payload.get("peak_rss_bytes"))
    if peak is None or peak <= 0:
        issues.append(f"missing positive peak_rss_bytes in {label}")
    timings = payload.get("timings_ms")
    if not isinstance(timings, dict):
        issues.append(f"missing timings_ms in {label}")
        return
    total = int_value(timings.get("total"))
    pre_handoff_total = int_value(timings.get("pre_handoff_total"))
    if total is None or total < 0:
        issues.append(f"missing nonnegative timings_ms.total in {label}")
    if pre_handoff_total is None or pre_handoff_total < 0:
        issues.append(f"missing nonnegative timings_ms.pre_handoff_total in {label}")
    if total is not None and pre_handoff_total is not None and total < pre_handoff_total:
        issues.append(f"timings_ms.total below pre_handoff_total in {label}")
    cuda_dispatch = int_value(timings.get("cuda_dispatch"))
    if cuda_dispatch is None or cuda_dispatch < 0:
        issues.append(f"missing nonnegative timings_ms.cuda_dispatch in {label}")


def check_split_telemetry(payload: dict[str, Any], issues: list[str],
    label: str) -> None:
    interval_rows = int_value(payload.get("frontier_compaction_interval_rows"))
    if interval_rows is None or interval_rows <= 0:
        issues.append(f"missing positive frontier_compaction_interval_rows in {label}")
    split = payload.get("static_reach_split_telemetry_ms")
    if not isinstance(split, dict):
        issues.append(f"missing static_reach_split_telemetry_ms in {label}")
        return
    for field in REQUIRED_SPLIT_TELEMETRY_FIELDS:
        value = int_value(split.get(field))
        if value is None or value < 0:
            issues.append(
                f"missing nonnegative static_reach_split_telemetry_ms.{field} in {label}"
            )


def check_equivalence(payload: dict[str, Any], issues: list[str], label: str) -> None:
    comparator_enabled = payload.get("comparator_enabled")
    status = payload.get("status")
    if status == "CUDA_STATIC_REACH_EQUIVALENCE_PASS":
        if comparator_enabled is not True:
            issues.append(f"comparator-disabled equivalence claim in {label}")
        if payload.get("equivalent") is not True:
            issues.append(f"equivalence row without equivalent=true in {label}")
        if payload.get("verdict_equal") is not True:
            issues.append(f"equivalence row without verdict_equal=true in {label}")
        if payload.get("handoff_equal") is not True:
            issues.append(f"equivalence claim without handoff equality in {label}")
        if payload.get("rss_scope") != "whole_equivalence_process":
            issues.append(f"equivalence row has wrong RSS scope in {label}")
    elif status == "CUDA_STATIC_REACH_STITCHED_TELEMETRY_PASS":
        if comparator_enabled is not False:
            issues.append(f"stitched telemetry row has comparator enabled in {label}")
        if payload.get("full_static_enabled") is not False:
            issues.append(f"stitched telemetry row has full static enabled in {label}")
        if payload.get("rss_scope") != "whole_stitched_only_process":
            issues.append(f"stitched telemetry row has wrong RSS scope in {label}")
        if boolish_true(payload.get("equivalent")) or boolish_true(payload.get("verdict_equal")):
            issues.append(f"stitched telemetry row claims equivalence in {label}")
    else:
        issues.append(f"case stdout has unaccepted status in {label}: {status!r}")
    if comparator_enabled is False and (
        status == "CUDA_STATIC_REACH_EQUIVALENCE_PASS"
        or boolish_true(payload.get("equivalent"))
        or boolish_true(payload.get("verdict_equal"))
        or boolish_true(payload.get("handoff_equal"))
    ):
        issues.append(f"comparator-disabled equivalence claim in {label}")
    if boolish_true(payload.get("verdict_equal")) and payload.get("handoff_equal") is not True:
        issues.append(f"verdict equality without handoff equality in {label}")


def check_case_payload(payload: dict[str, Any], issues: list[str], label: str) -> None:
    for key, expected in REQUIRED_PAYLOAD_FIELDS.items():
        if payload.get(key) != expected:
            issues.append(
                f"{key} mismatch in {label}: expected {expected!r}, got {payload.get(key)!r}"
            )
    require_non_claim(payload.get("proof_status"), issues, label)
    if CLAIM_PASS_RE.search(json.dumps(payload, sort_keys=True)):
        issues.append(f"claim-pass token found in {label}")
    check_equivalence(payload, issues, label)
    check_overflow_counters(payload, issues, label)
    check_zero_counter(payload, "interior_inner_seed_ports", issues, label)
    check_zero_counter(payload, "interior_outer_seed_ports", issues, label)
    check_zero_counter(payload, "retirement_reobserve_violations", issues, label)
    check_zero_counter(payload, "retirement_pending_edge_violations", issues, label)
    check_rss(payload, issues, label)
    check_split_telemetry(payload, issues, label)


def check_case_contract(
    case: dict[str, Any],
    payload: dict[str, Any],
    issues: list[str],
    label: str,
) -> None:
    contract = CASE_CONTRACTS.get(label)
    if contract is None:
        issues.append(f"case label is outside accepted campaign contract: {label}")
        return
    for key, expected in contract.items():
        case_value = case.get(key)
        payload_value = payload.get(key)
        if isinstance(expected, bool):
            if payload_value is not expected:
                issues.append(
                    f"case stdout {label} has wrong {key}: "
                    f"expected {expected!r}, got {payload_value!r}"
                )
            continue
        if isinstance(expected, int):
            if int_value(case_value) != expected:
                issues.append(
                    f"cases.jsonl:{label} has wrong {key}: "
                    f"expected {expected}, got {case_value!r}"
                )
            if int_value(payload_value) != expected:
                issues.append(
                    f"case stdout {label} has wrong {key}: "
                    f"expected {expected}, got {payload_value!r}"
                )
            continue
        if payload_value != expected:
            issues.append(
                f"case stdout {label} has wrong {key}: "
                f"expected {expected!r}, got {payload_value!r}"
            )


def check_campaign_log(root: Path, issues: list[str]) -> None:
    log_path = root / "logs" / "campaign.log"
    if not require_nonempty_file(log_path, issues, "campaign log"):
        return
    text = read_text(log_path)
    started: set[str] = set()
    ended: set[str] = set()
    for line in text.splitlines():
        match = re.search(r"\bCASE ([^ ]+)\b", line)
        if match:
            started.add(match.group(1))
        match = re.search(r"\bEND_CASE ([^ ]+) exit=([0-9]+)\b", line)
        if match:
            ended.add(match.group(1))
            if match.group(2) != "0":
                issues.append(
                    f"campaign log records nonzero END_CASE for {match.group(1)}: {match.group(2)}"
                )
    for label in sorted(started - ended):
        issues.append(f"campaign log has started case without END_CASE: {label}")


def check_host_metadata(root: Path, issues: list[str]) -> None:
    path = root / "host_metadata.txt"
    if not require_nonempty_file(path, issues, "host metadata"):
        return
    text = read_text(path)
    if "nvidia_smi_begin" not in text:
        issues.append("host_metadata.txt missing successful nvidia-smi capture")
    if not re.search(r"\bRTX[ -]?4090\b", text, re.IGNORECASE):
        issues.append("host_metadata.txt missing RTX 4090 evidence")
    if "vast_metadata_begin" not in text or "vast_metadata_end" not in text:
        issues.append("host_metadata.txt missing Vast metadata capture")


def summary_case_labels(summary: dict[str, Any]) -> set[str] | None:
    raw_labels = summary.get("case_labels")
    if isinstance(raw_labels, list):
        return {str(label) for label in raw_labels}
    raw_cases = summary.get("cases")
    if isinstance(raw_cases, list):
        labels = set()
        for case in raw_cases:
            if isinstance(case, dict) and isinstance(case.get("label"), str):
                labels.add(case["label"])
        return labels
    return None


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("artifact_dir", type=Path)
    parser.add_argument("--write-json", type=Path)
    args = parser.parse_args(argv)

    root = args.artifact_dir
    issues: list[str] = []
    checked_cases: list[str] = []

    if not root.is_dir():
        issues.append(f"artifact directory not found: {root}")
    status_path = root / "status.txt"
    if require_file(status_path, issues, "final status.txt"):
        status_lines = [line.strip() for line in read_text(status_path).splitlines() if line.strip()]
        final_status = status_lines[0] if status_lines else ""
        if final_status not in ACCEPTED_FINAL_STATUSES:
            issues.append(
                "final status is not accepted: "
                f"{final_status!r}; expected one of {sorted(ACCEPTED_FINAL_STATUSES)}"
            )
        if any(token in read_text(status_path) for token in ("RUNNING", "FAIL", "BLOCKED")):
            issues.append("final status.txt contains non-final or failure token")
        if CLAIM_PASS_RE.search(read_text(status_path)):
            issues.append("claim-pass token found in status.txt")
    else:
        final_status = ""

    summary = load_json(root / "summary.json", issues, "summary.json")
    require_file(root / "summary.md", issues, "summary.md")
    if isinstance(summary, dict):
        if summary.get("schema") not in ACCEPTED_SUMMARY_SCHEMAS:
            issues.append(f"summary.json has unaccepted schema: {summary.get('schema')!r}")
        require_non_claim(summary.get("proof_status"), issues, "summary.json")
        if final_status and summary.get("status") != final_status:
            issues.append(
                "summary/status mismatch: "
                f"summary.json status {summary.get('status')!r} != status.txt {final_status!r}"
            )
        if CLAIM_PASS_RE.search(json.dumps(summary, sort_keys=True)):
            issues.append("claim-pass token found in summary.json")
    summary_md = root / "summary.md"
    if summary_md.exists():
        summary_md_text = read_text(summary_md)
        if NON_CLAIM not in summary_md_text:
            issues.append("summary.md missing DIAGNOSTIC_NON_CLAIM")
        if CLAIM_PASS_RE.search(summary_md_text):
            issues.append("claim-pass token found in summary.md")

    environment = parse_kv_file(root / "environment.txt")
    if not environment:
        issues.append(f"missing or empty environment metadata: {root / 'environment.txt'}")
    else:
        require_non_claim(environment.get("proof_status"), issues, "environment.txt")
        if environment.get("cuda_arch") != "89":
            issues.append(
                f"environment.txt cuda_arch is not 89 for RTX 4090: "
                f"{environment.get('cuda_arch')!r}"
            )
        command = environment.get("command") or environment.get("producer_command")
        if not command or command == "unknown":
            issues.append(f"missing or stale command metadata in environment.txt: {command!r}")
        for key in ("branch", "commit"):
            value = environment.get(key, "")
            if not value or value == "unknown":
                issues.append(f"missing or stale {key} metadata in environment.txt: {value!r}")

    deployed = parse_kv_file(root / "deployed_source.txt")
    if not deployed:
        issues.append(f"missing or empty deployed source metadata: {root / 'deployed_source.txt'}")
    else:
        head = deployed.get("deployed_local_head", "")
        branch = deployed.get("deployed_local_branch", "")
        if not head or head == "unknown":
            issues.append(f"missing or stale deployed source head: {head!r}")
        if not branch or branch == "unknown":
            issues.append(f"missing or stale deployed source branch: {branch!r}")
        if environment.get("commit") and head and environment["commit"] != head:
            issues.append(
                "stale commit metadata: environment.txt commit "
                f"{environment['commit']!r} != deployed_source.txt head {head!r}"
            )
        if environment.get("branch") and branch and environment["branch"] != branch:
            issues.append(
                "stale branch metadata: environment.txt branch "
                f"{environment['branch']!r} != deployed_source.txt branch {branch!r}"
            )
        deployed_command = deployed.get("command") or deployed.get("producer_command")
        if not deployed_command or deployed_command == "unknown":
            issues.append(
                f"missing or stale command metadata in deployed_source.txt: {deployed_command!r}"
            )

    check_campaign_log(root, issues)
    check_host_metadata(root, issues)
    cases = load_jsonl(root / "cases.jsonl", issues)
    labels: set[str] = set()
    for index, case in enumerate(cases, start=1):
        label = str(case.get("label") or "")
        case_label = label or f"case[{index}]"
        if not label:
            issues.append(f"missing case label in cases.jsonl row {index}")
        elif label in labels:
            issues.append(f"duplicate case label in cases.jsonl: {label}")
        labels.add(label)
        require_non_claim(case.get("proof_status"), issues, f"cases.jsonl:{case_label}")
        exit_code = int_value(case.get("exit_code"))
        if exit_code is None:
            issues.append(f"missing exit_code in cases.jsonl:{case_label}")
        elif exit_code != 0:
            issues.append(f"nonzero exit_code in cases.jsonl:{case_label}: {exit_code}")

        for field in ("argv", "stdout", "stderr", "time", "exit_code_file"):
            rel = case.get(field)
            if not isinstance(rel, str) or not rel:
                issues.append(f"missing {field} path in cases.jsonl:{case_label}")
                continue
            path = artifact_path(root, rel, issues, f"cases.jsonl:{case_label} {field}")
            if path is None:
                continue
            label_for_file = f"{case_label} {field}"
            if not require_file(path, issues, label_for_file):
                continue
            if field == "argv" and not read_text(path).strip():
                issues.append(f"missing command metadata in {path}")
            if field in {"stdout", "time", "exit_code_file"} and not read_text(path).strip():
                issues.append(f"empty {field} artifact for {case_label}: {path}")
            if field == "exit_code_file":
                raw = read_text(path).strip()
                if raw != "0":
                    issues.append(f"nonzero exit code file for {case_label}: {raw!r}")
            if field == "stdout":
                payload = load_json(path, issues, label_for_file)
                if isinstance(payload, dict):
                    check_case_payload(payload, issues, f"case stdout {case_label}")
                    check_case_contract(case, payload, issues, case_label)
                    checked_cases.append(case_label)

    cases_dir = root / "cases"
    if cases_dir.exists():
        artifact_labels = {
            label
            for path in cases_dir.iterdir()
            if path.is_file()
            for label in [case_label_from_artifact(path)]
            if label is not None
        }
        for label in sorted(artifact_labels - labels):
            issues.append(f"manual case artifacts not listed in cases.jsonl: {label}")
    elif cases:
        issues.append(f"missing cases directory: {cases_dir}")

    if isinstance(summary, dict):
        labels_from_summary = summary_case_labels(summary)
        if labels_from_summary is None:
            issues.append("summary.json missing case labels")
        elif labels_from_summary != labels:
            issues.append(
                "summary/cases mismatch: "
                f"summary labels {sorted(labels_from_summary)} != cases.jsonl labels {sorted(labels)}"
            )
    missing_required = set(REQUIRED_CASE_CONTRACTS) - labels
    for label in sorted(missing_required):
        issues.append(f"missing required campaign case: {label}")

    payload = {
        "status": "LB_STATIC_REACH_CAMPAIGN_ACCEPTANCE_PASS" if not issues else "LB_STATIC_REACH_CAMPAIGN_ACCEPTANCE_REJECT",
        "proof_status": NON_CLAIM,
        "artifact_dir": str(root),
        "checked_cases": checked_cases,
        "issues": issues,
    }
    text = json.dumps(payload, indent=2, sort_keys=True)
    if args.write_json is not None:
        args.write_json.write_text(text + "\n", encoding="utf-8")
    print(text)
    return 0 if not issues else 1


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
