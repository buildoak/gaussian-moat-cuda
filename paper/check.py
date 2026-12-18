"""Replay the examples and selected evidence accompanying the TileOp paper.

With no options only Python 3.10+ and its standard library are needed.
Each line beginning with a dollar sign gives the command to run again.
"""
from __future__ import annotations

import argparse
import os
from pathlib import Path
import shlex
import subprocess
import sys
from tempfile import TemporaryDirectory
import time


ROOT = Path(__file__).resolve().parent.parent
EVIDENCE = Path("paper/evidence")
VERIFY = Path("verification")
RELEASE = EVIDENCE / "release"


def run(*args: str | Path) -> None:
    cmd = [str(x) for x in args]
    print(f"\n$ {shlex.join(cmd)}", flush=True)
    subprocess.run(cmd, check=True, cwd=ROOT)


def py(file: Path | str, *args: str | Path) -> None:
    run(sys.executable, "-B", file, *args)


def examples() -> None:
    print("Which mistakes would change the answer?")
    py(EVIDENCE / "lost-crossing/check.py")
    py(EVIDENCE / "witness-table/replay.py")
    py(EVIDENCE / "witness-table/letters.py")
    py(EVIDENCE / "columns/check.py")
    py(EVIDENCE / "columns/test_check.py")
    py(EVIDENCE / "columns/detour.py")
    py(EVIDENCE / "columns/reunion.py")
    py(RELEASE / "repeats.py")
    py(RELEASE / "thirty/check.py", "--check")
    py(VERIFY / "source32/turn/replay.py")
    py(VERIFY / "source32/turn/retreat.py")
    py(VERIFY / "origin-walk/bypass.py")
    py(VERIFY / "origin-walk/change.py")
    py(VERIFY / "origin-walk/meeting.py")
    py("formal/neighbor/verify.py")
    print("\nWhat did we keep from the large runs?")
    py(EVIDENCE / "replay.py", "--inventory")
    py(RELEASE / "verify.py", "--inventory")
    py(RELEASE / "overlap.py")
    py(EVIDENCE / "frontier/check.py")
    py(EVIDENCE / "source32/timers.py")
    py(EVIDENCE / "source34/count.py")
    py(VERIFY / "whole32/replay.py")
    print("\nDo our two checks on Tinsman's files agree?")
    py(VERIFY / "compare-curves/check.py", "--receipt-only")
    py(VERIFY / "compare-curves/pairs.py")
    py(VERIFY / "compare-curves/test_below.py")
    py("formal/enclosure/quick.py")
    py("formal/enclosure/test_quick.py")
    py(EVIDENCE / "endpoints.py")


def walks(native: Path | None) -> None:
    print("\nCan I jump from one prime to the next?")
    extra = ["--span-checker", native / "span_cert_check"] if native else []
    py(VERIFY / "direct-walk/verify.py", "--match-k40-sweep", *extra)
    py(VERIFY / "direct-walk/last_metre.py", *extra)
    py(VERIFY / "direct-walk/moving_collar.py", "--match-sweep")
    py(VERIFY / "direct-walk/three_jumps.py", "--match-sweep", *extra)
    py(VERIFY / "direct-walk/guest.py", "--match", *extra)
    py(VERIFY / "direct-walk/inlet.py", "--match", *extra)
    py(VERIFY / "compare-curves/below.py")
    py(VERIFY / "direct-annulus/change_farms.py", *extra)


def origin(native: Path | None, tmp: Path) -> None:
    print("\nCan I actually get to the proposed endpoint from one and one?")
    base = VERIFY / "origin-walk"
    opts = []
    if native:
        exe = tmp / "check_origin"
        run(os.environ.get("CXX", "c++"), "-O3", "-std=c++17", base / "check.cpp", "-o", exe)
        opts = ["--native", exe]
    for k in (34, 36):
        py(base / "verify.py", "--k", str(k), *opts)


def pictures() -> None:
    print("\nCan I reproduce the drawings?")
    run("node", EVIDENCE / "endpoint-audit.mjs")
    run("node", "paper/figures/replay.mjs")
    run("node", RELEASE / "thirty/build.mjs", "--check")
    run("node", EVIDENCE / "four/verify.mjs")
    run("node", EVIDENCE / "errors/test.mjs")
    for name in ("letters", "seam"):
        run("node", EVIDENCE / name / "replay.mjs")
    for name in ("four", "errors", "letters", "slide", "seam", "turn", "exit", "finish",
                 "sieve", "five", "bet", "bypass", "twelve", "runner", "split",
                 "witness-table/letters", "columns", "columns/reunion", "handover"):
        run("node", EVIDENCE / name / "build.mjs", "--check")
    run("node", "paper/experiments/build.mjs", "--check")


def compiled(build: Path, tmp: Path) -> None:
    print("\nWhat can a second program check on a CPU?")
    ranks, stitch = tmp / "ranks", tmp / "stitch"
    for exe, src in ((ranks, "check_ranks.cpp"), (stitch, "stitch_tiles.cpp")):
        run(os.environ.get("CXX", "c++"), "-O3", "-std=c++17", RELEASE / src, "-o", exe)
    py(EVIDENCE / "replay.py", "--build", build, "--grids")
    py(RELEASE / "verify.py", "--build", build, "--ranks", ranks)
    py(RELEASE / "stitch.py", "--checker", stitch)
    py(RELEASE / "hardware.py")
    py(RELEASE / "diagnostics.py", "--build", build)
    py(EVIDENCE / "lost-crossing/gpu.py", "--checks", build)
    py(EVIDENCE / "source32/replay.py", "--build", build)
    py(EVIDENCE / "source34/replay.py", "--build", build, "--ranks", ranks)
    py(VERIFY / "island/verify.py")
    py(VERIFY / "island/adjacent.py")
    py(VERIFY / "island/puncture.py")
    for check in ("edge_replay", "cuts", "except_two"):
        py(VERIFY / "direct-annulus" / (check + ".py"))
    py(VERIFY / "direct-annulus/tips.py", "--k", "34", "--match-tip")
    print("\nAt six the same width fails. Watch what happens to the upper bound.")
    py(VERIFY / "direct-annulus/tips.py", "--k", "36")
    print("\nNow use the wider ring. Rejoin its 24 pieces in C++ and in Python.")
    py(VERIFY / "direct-annulus/verify.py", "--controls", "--python-wide")
    py(VERIFY / "origin-walk/meeting.py")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--walks", action="store_true",
                        help="also check the landings on the direct annular walks")
    parser.add_argument("--origin", action="store_true",
                        help="also check both long walks from 1+i (quicker with --native)")
    parser.add_argument("--pictures", action="store_true",
                        help="also rebuild the figures and check the experiment book")
    parser.add_argument("--native", type=Path, metavar="BUILD",
                        help="use a CMake build of verification/ for the independent CPU checks")
    parser.add_argument("--lean", action="store_true",
                        help="also rebuild and check the mathematical library with Lean 4.22.0")
    args = parser.parse_args()
    if sys.version_info < (3, 10):
        parser.error("use Python 3.10 or later")
    if not __debug__ or os.environ.get("PYTHONOPTIMIZE"):
        parser.error("keep Python assertions enabled")
    build = args.native.resolve() if args.native else None
    if build:
        for tool in ("bz_exact_check", "tile_sample_check", "exact_global_uf", "span_cert_check",
                     "postflight_check", "source32_check"):
            binary = build / tool
            if not binary.is_file() or not os.access(binary, os.X_OK):
                parser.error(f"build {tool} first, expected an executable at {binary}")
    started = time.monotonic()
    print(f"Working directory {ROOT}", flush=True)
    examples()
    if args.walks:
        walks(build)
    if args.origin:
        with TemporaryDirectory(prefix="moat-start-") as work:
            origin(build, Path(work))
    if args.pictures:
        pictures()
    if build:
        with TemporaryDirectory(prefix="tileop-") as work:
            compiled(build, Path(work))
    if args.lean:
        py("formal/check.py")
        py("formal/verify_positivity.py", ".")
    print(f"\nRequested checks passed in {time.monotonic()-started:.1f} seconds.")
    print("No large sweep was repeated. A sample cannot rule out errors in unexamined tiles.")


if __name__ == "__main__":
    try:
        main()
    except (OSError, subprocess.CalledProcessError) as err:
        sys.exit(f"Check failed. {err}")
