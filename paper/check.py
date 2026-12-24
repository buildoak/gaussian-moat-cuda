# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Check the evidence for Global Connectivity in Implicit Graphs via Independent Local Computations.

The default checks reconstruct the measured sources and check the records
using Python's standard library. The native CPU checks also require patch.
Run individual commands from the repository root. No check uses a GPU.
"""

from __future__ import annotations

import argparse
import os
import shlex
import subprocess
import sys
import time
from pathlib import Path
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parent.parent
DATA = Path("paper/evidence")
VERIFY = Path("verification")
RUNS = DATA / "release"
DIRECT = VERIFY / "direct-annulus"
TOOLS = (
    "bz_exact_check",
    "tile_sample_check",
    "exact_global_uf",
    "span_cert_check",
    "postflight_check",
    "source32_check",
)


def run(*args: str | Path) -> None:
    cmd = [str(x) for x in args]
    print(f"\n$ {shlex.join(cmd)}", flush=True)
    subprocess.run(cmd, check=True, cwd=ROOT, env=dict(os.environ, PYTHON=sys.executable))


def py(file: Path, *args: str | Path) -> None:
    run(sys.executable, "-B", file, *args)


def examples(with_pictures: bool) -> None:
    py(Path("distribution/prepare_table.py"), "--check")
    py(DATA / "tested-source/verify.py")
    py(DATA / "components/check.py")
    py(DATA / "supplement/verify.py")
    if sys.version_info >= (3, 12):
        py(DATA / "connectivity/check.py")
    else:
        print("The additional connectivity replay needs Python 3.12 or later. Skipping it.")
    py(DATA / "periodic/check.py")
    py(DATA / "usage/check.py")
    py(DATA / "interface/check.py")
    py(DATA / "messages/check.py", *(["--rings"] if with_pictures else []))
    py(DATA / "bridge/check.py")
    py(DATA / "pin/check.py")
    py(DATA / "seven/check.py")
    py(DATA / "cut/check.py")
    py(DATA / "lost-crossing/check.py")
    py(DATA / "witness-table/replay.py")
    py(DATA / "witness-table/letters.py")
    py(RUNS / "repeats.py")
    py(RUNS / "hardware.py")
    py(DATA / "test_replay.py")
    py(DATA / "reports/check.py")  # Includes the two search-cost runs.
    py(DATA / "bands/check.py")
    py(VERIFY / "compare-paths/check_receipts.py")
    py(VERIFY / "compare-curves/check.py", "--receipt-only")
    py(DATA / "search-cost/test_verify.py")
    py(RUNS / "overlap.py")
    py(DATA / "source32/timers.py")
    py(DATA / "source32/one.py")


def pictures() -> None:
    run("node", DIRECT / "thresholds/test-radii.cjs")
    run("node", DATA / "four/verify.mjs", "formal/TileOp")
    run("node", DATA / "errors/test.mjs", "formal/TileOp/FourCut.lean")
    run("node", DATA / "letters/replay.mjs")
    run("node", DATA / "letters/order.mjs", "--check")
    run("node", DATA / "interface/build.mjs", "--check")
    run("node", DATA / "interface/test.mjs")
    run("node", DATA / "messages/test.mjs")
    run("node", DATA / "delivery/test.mjs")
    run("node", DATA / "bridge/test.mjs")
    run("node", DATA / "pin/test.mjs")
    run("node", DATA / "seven/test.mjs")
    for name in (
        "four",
        "errors",
        "letters",
        "messages",
        "delivery",
        "pin",
        "bridge",
        "seven",
        "slide",
        "sieve",
        "witness-table/letters",
        "handover",
    ):
        run("node", DATA / name / "build.mjs", "--check")


def compiled(build: Path, tmp: Path, legacy: bool) -> None:
    ranks, first = tmp / "ranks", tmp / "first"
    for exe, src in ((ranks, RUNS / "check_ranks.cpp"), (first, DATA / "frontier/column.cpp")):
        run(os.environ.get("CXX", "c++"), "-O3", "-std=c++17", src, "-o", exe)
    py(DATA / "replay.py", "--build", build, "--legacy-grids" if legacy else "--grids")
    py(RUNS / "verify.py", "--build", build, "--ranks", ranks)
    py(RUNS / "test_verify.py", "--build", build, "--ranks", ranks)
    py(DATA / "lost-crossing/gpu.py", "--checks", build)
    table = tmp / "first.csv"
    print(f"\n$ {shlex.quote(str(first))} > {shlex.quote(str(table))}", flush=True)
    with table.open("wb") as output:
        subprocess.run([first], stdout=output, check=True, cwd=ROOT)
    py(DATA / "frontier/check.py", "--direct", table)
    py(VERIFY / "source32/test_check.py", build / "source32_check")
    py(DATA / "source32/replay.py", "--build", build)
    run(build / "span_cert_check", DATA / "seven/walk.json")
    py(DIRECT / "verify.py", "--controls")
    for name in ("high", "lower", "k40"):
        py(DIRECT / "cuts.py", "--case", name)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--pictures", action="store_true", help="check the worked examples with Node.js"
    )
    parser.add_argument(
        "--native", type=Path, metavar="BUILD", help="use a CMake build of verification/"
    )
    parser.add_argument(
        "--legacy-grids",
        action="store_true",
        help="also hash the older coordinate streams (requires --native)",
    )
    parser.add_argument(
        "--cuts32", type=Path, metavar="DIR", help="also merge the 64 external K32 strips"
    )
    args = parser.parse_args()
    if sys.version_info < (3, 10):
        parser.error("use Python 3.10 or later")
    if not __debug__ or os.environ.get("PYTHONOPTIMIZE"):
        parser.error("keep Python assertions enabled")
    if args.legacy_grids and not args.native:
        parser.error("--legacy-grids requires --native")
    if args.native:
        build = args.native.resolve()
        for tool in TOOLS:
            exe = build / tool
            if not exe.is_file() or not os.access(exe, os.X_OK):
                parser.error(f"expected an executable at {exe}")
    started = time.monotonic()
    print(f"Working directory {ROOT}", flush=True)
    examples(args.pictures)
    py(DIRECT / "thresholds/test_thresholds.py")
    py(DIRECT / "thresholds/radii.py")
    native_walk = ["--native", build / "span_cert_check"] if args.native else []
    py(DIRECT / "thresholds/check.py", *native_walk)
    py(DATA / "search-cost/test_translate.py")
    py(DATA / "search-cost/translate.py", *native_walk)
    if args.pictures:
        pictures()
    if args.native:
        with TemporaryDirectory(prefix="tileop-") as work:
            compiled(build, Path(work), args.legacy_grids)
    else:
        py(DATA / "replay.py", "--inventory")
        py(RUNS / "verify.py", "--inventory")
        py(DATA / "frontier/check.py")
    opts = ["--arithmetic"] if args.native else []
    if args.cuts32:
        opts.extend(["--cuts", str(args.cuts32.resolve())])
    py(VERIFY / "whole32/replay.py", *opts)
    print(f"\nRequested checks passed in {time.monotonic() - started:.1f} seconds.")
    print("No full sweep was repeated. A sample cannot rule out errors in unexamined tiles.")


if __name__ == "__main__":
    try:
        main()
    except (OSError, subprocess.CalledProcessError) as err:
        sys.exit(f"Check failed. {err}")
