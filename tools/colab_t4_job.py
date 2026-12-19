"""Pack before use. Default is the T4 audit. For warm runs add --benchmark T4, L4 or G4."""

import argparse

import base64
import gzip
from hashlib import sha256
from io import BytesIO
import json
import os
from pathlib import Path
import subprocess
import sys
import tarfile
import tempfile
import time

PROBE = '__PROBE__'
COMMIT = '__SOURCE_SHA__'
DIGEST = '__PAYLOAD_SHA__'
ARCHIVE = '__PACKED_ARCHIVE__'
CUDA = "tiles-maxxing/cuda-campaign-v2-sqrt-36"
START = time.monotonic()


def run(*args, limit=30, output=None):
    print("+", *args, flush=True)
    # Limit the entire sequence, including CMake and its compiler children.
    remaining = 330 - (time.monotonic() - START)
    if remaining <= 0:
        raise TimeoutError("Colab job budget exhausted")
    proc = subprocess.run(["timeout", "-k", "5", str(min(limit, remaining)), *args],
                          stdout=subprocess.PIPE, stderr=subprocess.STDOUT if not output else None)
    if not output or proc.returncode:
        print(proc.stdout.decode(errors="replace")[-4000:], flush=True)
    proc.check_returncode()
    if output:
        Path(output).write_bytes(proc.stdout)
    return proc.stdout


def send(name, path=None):
    data = Path(path or name).read_bytes()
    encoded = base64.b64encode(gzip.compress(data, mtime=0)).decode()
    print("GMBENCH" if path else "GMFILE", name, sha256(data).hexdigest(), encoded, flush=True)


def add_repeat_driver():
    # Only the disposable source tree changes. Keep the CUDA context alive
    # across trials, but reconstruct all campaign state on each invocation.
    path = Path(CUDA) / "apps/campaign_main_cuda.cpp"
    source = path.read_text()
    entry = "int main(int argc, char** argv) {"
    if source.count(entry) != 1:
        raise RuntimeError("Unexpected campaign entry point")
    source = source.replace(entry, "static int run_campaign_once(int argc, char** argv) {")
    source += r"""
int main(int argc, char** argv) {
  if (argc < 2 || std::string(argv[1]) != "--colab-repeat")
    return run_campaign_once(argc, argv);
  argv[1] = argv[0];
  const auto root = std::filesystem::current_path();
  for (int i = 0; i < 4; ++i) {
    const auto dir = root / ("bench" + std::to_string(i));
    if (!std::filesystem::create_directory(dir)) return 2;
    std::filesystem::current_path(dir);
    const int rc = run_campaign_once(argc - 1, argv + 1);
    std::filesystem::current_path(root);
    if (rc) return rc;
  }
  return 0;
}
"""
    path.write_text(source)
    print("Repeat driver SHA256", sha256(path.read_bytes()).hexdigest(), flush=True)


def benchmark(base):
    run(base[0], "--colab-repeat", *base[1:], "--r-inner", "1048576", "--r-outer", "1056768",
        "--chunk-size", "4096", "--telemetry", "audit", "--tile-sample-count", "512",
        "--sample-manifest", "manifest.json", "--tile-sample-out", "samples.jsonl",
        "--profile", "profile.json", limit=115)
    hashes = set()
    for i in range(4):
        folder = Path(f"bench{i}")
        profile = json.loads((folder / "profile.json").read_bytes())
        t = profile["tiles"]
        if not (t["active"] == t["produced"] == t["ingested"] == 107490):
            raise ValueError("Incomplete benchmark")
        if any(profile["overflow_counters"].values()) or any(profile["host_tileop_counters"].values()):
            raise ValueError("Benchmark overflow")
        digest = sha256((folder / "samples.jsonl").read_bytes()).hexdigest()
        print("GMTRIAL", i, digest, flush=True)
        hashes.add(digest)
        send(f"profile{i}.json", folder / "profile.json")
    if len(hashes) != 1:
        raise ValueError("Inconsistent trial samples")
    for name in ("manifest.json", "samples.jsonl"):
        send(name, Path("bench3") / name)
    print("Remote benchmark finished at", round(time.monotonic() - START, 2), flush=True)
    print("GM_BENCH_PASS", flush=True)


def check(target):
    gpu = run("nvidia-smi", "--query-gpu=name,compute_cap,memory.total,driver_version",
              "--format=csv,noheader").decode().splitlines()
    model, cc = {"T4": ("T4", "7.5"), "L4": ("NVIDIA L4", "8.9"), "G4": ("Blackwell", "12.0")}[target or "T4"]
    if len(gpu) != 1 or model not in gpu[0] or f", {cc}," not in gpu[0]:
        raise RuntimeError(f"Expected one {model}")
    arch = cc.replace(".", "")
    if target:
        Path("probe.py").write_text(PROBE)
        run(sys.executable, "probe.py", target, limit=40)
    run("nvcc", "--version")
    run("g++", "--version")
    run("cmake", "--version")
    run(sys.executable, "-c", "import mpmath; print(mpmath.__version__)")
    bundle = base64.b64decode(ARCHIVE, validate=True)
    if sha256(bundle).hexdigest() != DIGEST:
        raise ValueError("Damaged source bundle")
    print("Source", COMMIT, DIGEST, flush=True)
    with tarfile.open(fileobj=BytesIO(bundle), mode="r:*") as tar:
        tar.extractall(filter="data")

    if target:
        add_repeat_driver()
    run("cmake", "-S", CUDA, "-B", "build", "-DCMAKE_BUILD_TYPE=Release",
        "-DK_SQ=36", "-DCMAKE_CUDA_ARCHITECTURES=" + arch,
        "-DGAUSSIAN_MOAT_GIT_COMMIT=" + COMMIT,
        "-DFETCHCONTENT_SOURCE_DIR_NLOHMANN_JSON=" + str(Path("json").resolve()),
        "-DFETCHCONTENT_FULLY_DISCONNECTED=ON", "-DUV_EXECUTABLE=OFF",
        "-DPython3_EXECUTABLE=" + sys.executable)
    run("cmake", "--build", "build", "-j2", "--target", "cuda_vs_cpu_diff",
        "cuda_tile_capture", "campaign_main_cuda", limit=235)
    print("Build finished at", round(time.monotonic() - START, 2), "seconds", flush=True)
    run("sha256sum", "build/cuda_vs_cpu_diff", "build/cuda_tile_capture", "build/campaign_main_cuda")
    run("ctest", "--test-dir", "build", "-R", "^cuda_vs_cpu_diff_", "--no-tests=error",
        "--output-on-failure")
    run("build/cuda_tile_capture", output="capture.json")
    send("capture.json")
    for mode, marker in [("--m4", b"M4 debug parity"), ("--k5", b"K1-K5 full TileOp parity")]:
        diff = run("build/cuda_vs_cpu_diff", "--r-inner", "80000000", "--r-outer", "80008192",
                   "--sample", "64", mode)
        if b"cuda_vs_cpu_diff: 64 tile(s) matched " + marker not in diff:
            raise RuntimeError("Missing nonempty CPU parity result")

    base = ["build/campaign_main_cuda", "--k-sq", "36", "--region", "full-octant",
            "--exact-integer-bz", "--no-early-exit"]
    tiny = run(*base, "--r-inner", "100", "--r-outer", "478", "--chunk-size", "64")
    if b"VERDICT: SPANNING" not in tiny:
        raise RuntimeError("Tiny octant regression")
    result = run(*base, "--r-inner", "262144", "--r-outer", "270336", "--chunk-size", "4096",
                 "--telemetry", "audit", "--tile-sample-count", "512",
                 "--sample-manifest", "manifest.json", "--tile-sample-out", "samples.jsonl",
                 "--emit-span-cert", "span.json", "--profile", "profile.json", limit=55)
    Path("campaign.log").write_bytes(result)
    for name in ["campaign.log", "profile.json", "manifest.json", "samples.jsonl", "span.json"]:
        send(name)
    profile = json.loads(Path("profile.json").read_bytes())
    t = profile["tiles"]
    if not (t["active"] == t["produced"] == t["ingested"] > 0):
        raise ValueError("Incomplete ingest")
    if any(profile["overflow_counters"].values()) or any(profile["host_tileop_counters"].values()):
        raise ValueError("Overflow")
    print("Remote test seconds", round(time.monotonic() - START, 2), flush=True)
    print("GM_REMOTE_PASS", flush=True)
    if target:
        benchmark(base)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--benchmark", choices=["G4", "L4", "T4"])
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as work:
        original = Path.cwd()
        try:
            os.chdir(work)
            check(args.benchmark)
        finally:
            os.chdir(original)
