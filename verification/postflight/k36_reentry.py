#!/usr/bin/env python3
# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Bounded static-annulus reentry: plan locally; build/run on a CUDA host.

This does not rent, stop, or destroy an instance. Its deadlines bound child
processes, not cloud billing. Retrieve evidence and destroy the rental separately.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import platform
import re
import shutil
import signal
import subprocess
import sys
import tarfile
import time

sys.dont_write_bytecode = True
import postflight_orchestrate as pf

ROOT = Path(__file__).resolve().parents[2]
CUDA = "tiles-maxxing/cuda-campaign-v2-sqrt-36"
ROWS = ((15782, "SPANNING"), (17000, "MOAT"), (20000, "MOAT"))


class ReentryError(RuntimeError):
    pass


def require(condition, message):
    if not condition:
        raise ReentryError(message)


def digest(path):
    h = hashlib.sha256()
    with Path(path).open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            h.update(block)
    return h.hexdigest()


def write(path, value):
    Path(path).write_text(json.dumps(value, indent=2, sort_keys=True) + "\n")


def fresh(path):
    # Do not permit cached profiles, reports, or CMake state to enter a new run.
    Path(path).mkdir(parents=True, exist_ok=False)


def verify_source(repo, sha):
    require((repo / ".git").exists(), "requires a clean git checkout; clone the pinned git bundle")
    def git(*args):
        return subprocess.check_output(["git", "-C", str(repo), *args], text=True).strip()
    require(git("rev-parse", "HEAD") == sha, "source HEAD differs from requested SHA")
    require(not git("status", "--porcelain", "--untracked-files=all"), "source checkout must be clean")
    return {"kind": "clean-git", "commit": sha, "branch": git("branch", "--show-current")}


def effective_memory():
    available = int(re.search(r"MemAvailable:\s+(\d+)", Path("/proc/meminfo").read_text()).group(1)) * 1024
    evidence = {"host_available_bytes": available, "cgroup_limits": []}
    pairs = {(Path("/sys/fs/cgroup/memory.max"), Path("/sys/fs/cgroup/memory.current")),
             (Path("/sys/fs/cgroup/memory/memory.limit_in_bytes"), Path("/sys/fs/cgroup/memory/memory.usage_in_bytes"))}
    for line in Path("/proc/self/cgroup").read_text().splitlines():
        _, controllers, relative = line.split(":", 2)
        if controllers == "" or "memory" in controllers.split(","):
            base = Path("/sys/fs/cgroup") if controllers == "" else Path("/sys/fs/cgroup/memory")
            current = base / relative.lstrip("/")
            while current.is_relative_to(base):
                names = ("memory.max", "memory.current") if controllers == "" else ("memory.limit_in_bytes", "memory.usage_in_bytes")
                pairs.add((current / names[0], current / names[1]))
                current = current.parent
    for limit_path, current_path in sorted(pairs):
        if Path(limit_path).exists():
            limit = Path(limit_path).read_text().strip()
            if limit != "max":
                current = int(Path(current_path).read_text())
                available = min(available, max(0, int(limit) - current))
                evidence["cgroup_limits"].append({"path": str(limit_path), "limit": int(limit), "current": current})
    evidence["effective_available_bytes"] = available
    return evidence


def group_rss(pgid):
    # Soft guard, polled each second; shared pages can be counted more than once.
    total = 0
    for path in Path("/proc").glob("[0-9]*/stat"):
        try:
            fields = path.read_text().rsplit(")", 1)[1].split()
            if int(fields[2]) == pgid:
                total += int(fields[21]) * os.sysconf("SC_PAGE_SIZE")
        except (OSError, ValueError, IndexError):
            continue  # Process exited during the snapshot.
    return total


def run_process(command, logs, label, seconds, deadline, env=None, timed=True, rss_gib=40, cwd=None):
    """Persist process status even for exec errors/timeouts, independent of profiles."""
    logs = Path(logs).absolute()
    logs.mkdir(parents=True, exist_ok=True)
    record = {"command": list(map(str, command)), "started_unix": time.time(),
              "timeout_seconds": seconds, "returncode": None, "timed_out": False,
              "peak_group_rss_bytes": 0, "rss_guard_gib": rss_gib,
              "cwd": str(Path.cwd() if cwd is None else Path(cwd).absolute())}
    started = time.monotonic()
    process = None
    try:
        child_cwd = Path(record["cwd"]).resolve(strict=True)
        require(child_cwd.is_dir(), "child working directory is not a directory")
        record["cwd"] = str(child_cwd)
        remaining = min(seconds, deadline - started)
        require(remaining > 0, "total experiment deadline exhausted")
        launched = record["command"]
        if timed:
            launched = ["/usr/bin/time", "-v", "-o", str(logs / f"{label}.resources.txt"), *launched]
        record["launched_command"] = launched
        with (logs / f"{label}.stdout.log").open("w") as stdout, (logs / f"{label}.stderr.log").open("w") as stderr:
            process = subprocess.Popen(launched, stdout=stdout, stderr=stderr, env=env,
                                       start_new_session=True, cwd=child_cwd)
            while True:
                record["peak_group_rss_bytes"] = max(record["peak_group_rss_bytes"], group_rss(process.pid))
                require(record["peak_group_rss_bytes"] <= rss_gib * 2**30, f"{label}: process-group RSS soft guard exceeded")
                left = started + remaining - time.monotonic()
                if left <= 0:
                    record["timed_out"] = True
                    raise ReentryError(f"{label}: timeout after {remaining:.1f}s")
                try:
                    record["returncode"] = process.wait(timeout=min(1, left))
                    break
                except subprocess.TimeoutExpired:
                    continue
        require(record["returncode"] == 0, f"{label}: child exit {record['returncode']}")
        return record
    except BaseException as exc:
        record["error"] = str(exc)
        raise
    finally:
        if process is not None and (process.poll() is None or "error" in record):
            # Kill the complete child group, including CMake/compiler grandchildren.
            try:
                os.killpg(process.pid, signal.SIGTERM)
                process.wait(timeout=5)
            except subprocess.TimeoutExpired:
                os.killpg(process.pid, signal.SIGKILL)
                process.wait()
            except ProcessLookupError:
                pass
            # The group leader may exit before a grandchild that ignored TERM.
            try:
                os.killpg(process.pid, signal.SIGKILL)
            except ProcessLookupError:
                pass
            record["returncode"] = process.returncode
        record["elapsed_seconds"] = time.monotonic() - started
        write(logs / f"{label}.process.json", record)


def campaign_command(args, width, verdict, rowdir):
    command = [str(args.out / "build-cuda/campaign_main_cuda"), "--k-sq", "36",
               "--r-inner", "80000000", "--r-outer", str(80000000 + width),
               "--region", "full-octant", "--chunk-size", str(args.chunk_size),
               "--no-early-exit", "--telemetry", "audit", "--tile-sample-count", "512",
               "--sample-manifest", str(rowdir / "samples.manifest.json"),
               "--tile-sample-out", str(rowdir / "samples.tiles.jsonl"),
               "--profile", str(rowdir / "profile.json")]
    if verdict == "SPANNING":
        command += ["--emit-span-cert", str(rowdir / "span-cert.json")]
    return command


def validate_profile(profile, manifest, samples, command, sha, width, verdict, arch):
    shape = {"k_sq": 36, "r_inner": 80000000, "r_outer": 80000000 + width, "width": width}
    require(profile.get("radii") == shape, "unexpected profile row geometry")
    require(profile.get("region") == "full-octant", "unexpected region")
    require(profile.get("verdict") == verdict, "unexpected detector verdict")
    require(profile.get("command") == command, "profile command/provenance mismatch")
    build = profile.get("build", {})
    require(build.get("commit") == sha, "profile commit/provenance mismatch")
    require(build.get("cuda_arch") == f"sm_{arch}", "profile CUDA architecture mismatch")
    require(build.get("identity") == f"campaign_main_cuda:{sha}:sm_{arch}", "profile build identity mismatch")
    require(profile.get("telemetry_level") == "audit" and isinstance(profile.get("stats_v2"), dict), "audit stats_v2 missing")
    require(profile.get("early_exit_enabled") is False and profile.get("early_exit_taken") is False, "full ingest required")
    tiles = profile.get("tiles", {})
    active = tiles.get("active")
    require(type(active) is int and active > 0 and tiles.get("produced") == active and tiles.get("ingested") == active, "incomplete tile ingest")
    for key, value in shape.items():
        require(manifest.get(key) == value, f"sample manifest {key} mismatch")
    require(manifest.get("region") == "full-octant", "manifest region mismatch")
    require(manifest.get("sample_count") == 512 and manifest.get("target_tile_samples") == 512, "exact 512 manifested samples required")
    count, _ = pf.count_jsonl_samples(samples)
    require(count == 512, "sample JSONL count differs from 512")


def accept_report(report, verdict, child_record):
    require(child_record.get("returncode") == 0 and not child_record.get("timed_out"), "postflight child did not succeed")
    expected = "SPAN_PROOF_PASS" if verdict == "SPANNING" else "TILE_SAMPLE_AUDIT_PASS"
    require(report.get("status") == expected, f"requested evidence grade {expected} not reached")
    require(not report.get("errors"), "postflight errors present")
    detail = report.get("detail", {})
    require(detail.get("sample_audit") == "PASS", "independent sample audit missing")
    require(detail.get("verdict") == verdict, "report verdict mismatch")


def check_row(args, width, verdict, rowdir, command, deadline, env):
    profile_path = rowdir / "profile.json"
    manifest_path, samples = rowdir / "samples.manifest.json", rowdir / "samples.tiles.jsonl"
    profile, manifest = pf.load_json(profile_path), pf.load_json(manifest_path)
    validate_profile(profile, manifest, samples, command, args.source_sha, width, verdict, args.cuda_arch)
    checkdir = rowdir / "postflight"
    fresh(checkdir)
    sample_result = run_process([str(args.out / "build-verification/tile_sample_check"),
                                "--manifest", str(manifest_path), "--samples", str(samples)],
                               checkdir, "tile-sample", args.check_timeout, deadline, env)
    cert = rowdir / "span-cert.json" if verdict == "SPANNING" else None
    row = pf.build_row(profile, profile_path, "audit", "audit", verdict == "SPANNING")
    bundle = pf.build_bundle(profile_path, profile, row, None, manifest_path, samples,
                             cert, rowdir / "campaign.stdout.log", sample_result)
    bundle_path, report_path = checkdir / "bundle.json", checkdir / "report.json"
    write(bundle_path, bundle)
    # Never use wrapper success or an earlier report as evidence of this child.
    require(not report_path.exists(), "stale postflight report")
    child = run_process([str(args.out / "build-verification/postflight_check"), str(bundle_path),
                         "--report", str(report_path)], checkdir, "postflight",
                        args.check_timeout, deadline, env)
    report = pf.load_json(report_path)
    accept_report(report, verdict, child)
    return {"width": width, "verdict": verdict, "status": report["status"]}


def build_steps(args):
    cuda_build, verification_build = args.out / "build-cuda", args.out / "build-verification"
    return [
        ("configure-cuda", ["cmake", "-S", str(args.repo / CUDA), "-B", str(cuda_build),
                            "-DCMAKE_BUILD_TYPE=Release", "-DK_SQ=36",
                            f"-DPython3_EXECUTABLE={sys.executable}", "-DUV_EXECUTABLE=UV_EXECUTABLE-NOTFOUND",
                            f"-DCMAKE_CUDA_ARCHITECTURES={args.cuda_arch}",
                            f"-DGAUSSIAN_MOAT_GIT_COMMIT={args.source_sha}"]),
        ("configure-verification", ["cmake", "-S", str(args.repo / "verification"), "-B", str(verification_build),
                                    "-DCMAKE_BUILD_TYPE=Release", f"-DPython3_EXECUTABLE={sys.executable}"]),
        ("build-cuda", ["cmake", "--build", str(cuda_build), "--parallel", str(args.jobs)]),
        ("build-verification", ["cmake", "--build", str(verification_build), "--parallel", str(args.jobs)]),
        ("ctest-cuda", ["ctest", "--test-dir", str(cuda_build), "--output-on-failure", "--timeout", "180"]),
        ("ctest-verification", ["ctest", "--test-dir", str(verification_build), "--output-on-failure", "--timeout", "180"]),
    ]


def smoke(args, deadline, env):
    rowdir = args.out / "smoke"
    fresh(rowdir)
    command = campaign_command(args, 15782, "SPANNING", rowdir)
    command[command.index("--r-inner") + 1] = "100"
    command[command.index("--r-outer") + 1] = "500"
    run_process(command, rowdir, "campaign", 180, deadline, env)
    profile = pf.load_json(rowdir / "profile.json")
    require(profile.get("verdict") == "SPANNING" and profile.get("command") == command
            and profile.get("build", {}).get("commit") == args.source_sha, "smoke profile mismatch")
    run_process([str(args.out / "build-verification/tile_sample_check"), "--manifest",
                 str(rowdir / "samples.manifest.json"), "--samples", str(rowdir / "samples.tiles.jsonl")],
                rowdir, "tile-sample", 180, deadline, env)
    run_process([str(args.out / "build-verification/span_cert_check"), str(rowdir / "span-cert.json")],
                rowdir, "span-cert", 180, deadline, env)


def collect(out):
    """Bundle evidence after either success or failure; exclude build products."""
    paths = sorted(p for p in out.rglob("*") if p.is_file()
                   and not p.relative_to(out).parts[0].startswith("build-")
                   and p.name != "SHA256SUMS")
    (out / "SHA256SUMS").write_text("".join(f"{digest(p)}  {p.relative_to(out)}\n" for p in paths))
    archive = out.with_name(out.name + ".evidence.tar.gz")
    require(not archive.exists(), "evidence archive already exists")
    with tarfile.open(archive, "w:gz") as target:
        for path in paths + [out / "SHA256SUMS"]:
            target.add(path, arcname=str(Path(out.name) / path.relative_to(out)), recursive=False)
    archive.with_name(archive.name + ".sha256").write_text(f"{digest(archive)}  {archive.name}\n")
    return archive


def execute(args):
    require(platform.system() == "Linux", "execute requires the remote Linux CUDA host")
    require(args.repo == ROOT.resolve(), "--repo must match this driver's source checkout")
    require(not args.out.is_relative_to(args.repo), "output/builds must be outside source tree")
    require(not args.out.with_name(args.out.name + ".evidence.tar.gz").exists(), "output archive already exists")
    fresh(args.out)
    def interrupted(signum, frame):
        raise KeyboardInterrupt(f"received signal {signum}")
    previous_term = signal.signal(signal.SIGTERM, interrupted)
    deadline = time.monotonic() + args.total_timeout
    env = os.environ.copy()
    env["PYTHONDONTWRITEBYTECODE"] = "1"
    summary = {"mode": "static-annulus", "status": "REJECT", "rows": []}
    try:
        write(args.out / "config.json", {k: str(v) if isinstance(v, Path) else v for k, v in vars(args).items()})
        write(args.out / "source.json", verify_source(args.repo, args.source_sha))
        require(shutil.disk_usage(args.out).free >= args.min_disk_gib * 2**30, "insufficient free disk")
        memory = effective_memory()
        write(args.out / "memory-before.json", memory)
        require(memory["effective_available_bytes"] >= args.min_host_memory_gib * 2**30, "insufficient available host/cgroup RAM")
        # Explicit whitelist: no cloud keys or full environment dump in artifacts.
        write(args.out / "environment.json", {"platform": platform.platform(), "python": sys.version,
              "variables": {k: env.get(k) for k in ("CUDA_VISIBLE_DEVICES", "OMP_NUM_THREADS", "CC", "CXX", "CUDACXX")}})
        logs = args.out / "logs"
        for label, command in [("nvidia-smi", ["nvidia-smi"]), ("nvcc", ["nvcc", "--version"]),
                               ("cmake", ["cmake", "--version"]), ("compiler", ["g++", "--version"]),
                               ("mpmath", [sys.executable, "-c", "import mpmath; print(mpmath.__version__); assert mpmath.__version__ == '1.3.0'"]),
                               ("gpu-processes", ["nvidia-smi", "--query-compute-apps=pid", "--format=csv,noheader"]),
                               ("gpu-memory", ["nvidia-smi", "--query-gpu=memory.total", "--format=csv,noheader,nounits"])]:
            run_process(command, logs, label, 30, deadline, env)
        require(not (logs / "gpu-processes.stdout.log").read_text().strip(), "GPU already has compute processes")
        memory_rows = (logs / "gpu-memory.stdout.log").read_text().splitlines()
        require(len(memory_rows) == 1 and int(memory_rows[0]) >= 12000, "requires one isolated GPU with >=12GB VRAM")
        for label, command in build_steps(args):
            run_process(command, logs, label, 300 if label.startswith("ctest") else args.build_timeout, deadline, env)
        binaries = [args.out / "build-cuda/campaign_main_cuda", args.out / "build-verification/tile_sample_check",
                    args.out / "build-verification/postflight_check", args.out / "build-verification/span_cert_check"]
        write(args.out / "executables.json", {str(p.relative_to(args.out)): digest(p) for p in binaries})
        for name in ("cuda", "verification"):
            shutil.copyfile(args.out / f"build-{name}/CMakeCache.txt", args.out / f"cmake-{name}.txt")
        smoke(args, deadline, env)
        for width, verdict in ROWS:
            rowdir = args.out / f"w{width}"
            fresh(rowdir)
            command = campaign_command(args, width, verdict, rowdir)
            run_process(command, rowdir, "campaign", args.span_timeout if verdict == "SPANNING" else args.row_timeout, deadline, env)
            summary["rows"].append(check_row(args, width, verdict, rowdir, command, deadline, env))
            write(args.out / "result.json", summary)
        summary["status"] = "K36_REENTRY_PASS"
        return 0
    except (Exception, KeyboardInterrupt) as exc:
        summary["error"] = f"{type(exc).__name__}: {exc}"
        print(summary["error"], file=sys.stderr)
        return 1
    finally:
        write(args.out / "result.json", summary)
        try:
            print(f"Evidence: {collect(args.out)}")
        finally:
            signal.signal(signal.SIGTERM, previous_term)


def parse_args(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=("plan", "execute"))
    parser.add_argument("--repo", type=Path, default=ROOT)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--source-sha", required=True, help="full SHA of clean git checkout (e.g. cloned git bundle)")
    parser.add_argument("--cuda-arch", default="89")
    for flag, default in (("jobs", 4), ("chunk-size", 200000), ("total-timeout", 3600),
                          ("build-timeout", 1200), ("span-timeout", 900), ("row-timeout", 900),
                          ("check-timeout", 300), ("min-host-memory-gib", 48), ("min-disk-gib", 15)):
        parser.add_argument(f"--{flag}", type=int, default=default)
    args = parser.parse_args(argv)
    require(re.fullmatch(r"[0-9a-f]{40}", args.source_sha), "--source-sha must be full lowercase 40-digit SHA")
    require(re.fullmatch(r"[0-9]{2,3}", args.cuda_arch), "--cuda-arch must be one numeric architecture")
    for key, value in vars(args).items():
        if type(value) is int:
            require(value > 0, f"{key} must be positive")
    args.repo, args.out = args.repo.resolve(), args.out.resolve()
    return args


def main(argv=None):
    try:
        args = parse_args(argv)
        if args.mode == "plan":
            print(json.dumps({"mode": "static-annulus", "source_sha": args.source_sha,
                              "build_steps": build_steps(args), "total_timeout_seconds": args.total_timeout,
                              "smoke": "R100..500: full-ingest CUDA SPANNING, independent samples and coordinate certificate",
                              "billing": "no cloud actions; deadlines do not stop billing",
                              "rows": [{"width": width, "expected": verdict,
                                        "command": campaign_command(args, width, verdict, args.out / f"w{width}")}
                                       for width, verdict in ROWS]}, indent=2))
            return 0
        return execute(args)
    except (ReentryError, OSError) as exc:
        print(f"k36_reentry: {exc}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.dont_write_bytecode = True
    raise SystemExit(main())
