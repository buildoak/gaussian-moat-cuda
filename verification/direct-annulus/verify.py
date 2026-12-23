# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Check public evidence, recount the integer octant, optionally replay bounded controls."""
from __future__ import annotations

import argparse
from pathlib import Path
import subprocess
import sys
import tempfile

from records import (
    CASES, EVIDENCE, HERE, ORIGINAL, SHARED, build, check_record, checksums, compile_one, digest,
    exact, original_source, parse, require, source_check,
)
from receipts import single_run, verify_execution


def controls(temp: Path, geo: Path) -> None:
    """Reconstruct the two historical source identities and compare fresh runs."""
    initial = compile_one(temp/"independent36.cpp", temp/"initial36")
    current = build(temp, 36)
    for name, bounds, expected in [
        ("demo", None, "5fba98764385ccdb161da3fac819fa3fcdf8b16a2736594c96410d1d50d6f1ae"),
        ("high", (0, 128), None),
        ("high", (20000000, 20006144),
         "85f4dde843ed52a31ee991d1aa7607b38b65c883ede0bf498f3c13abf58bcd89"),
        ("high", (56579584, 56579708), None),
        ("lower", (43833000, 43835048), None),
        ("k40", (400000000, 400000256),
         "82cd8b27adf86f7f513bca090ae193c4bb54768529019bd098586d28d5ea77cd"),
    ]:
        case = CASES[name]
        args = case.args()
        if bounds:
            args += ["--x-begin", str(bounds[0]), "--x-end", str(bounds[1])]
        if case.k == 40:
            current = build(temp, 40)
        result = subprocess.check_output([str(current), *args, "--slab", "64"])
        if case.k == 36:
            historical = subprocess.check_output([str(initial), *args, "--slab", "127"])
            exact(digest(historical), digest(result), "initial/shared K36 output")
        if expected:
            exact(digest(result), expected, "reference control")
        check_record(parse(result), case, geo, bounds)
        print(f"PASS {name} {bounds or 'full'} {digest(result)}")


def check_sweep_log(record: bytes, manifest: dict, log: bytes) -> None:
    """Match the final counters, timing and full progress log to the four-worker run."""
    runs = [r for r in manifest["runs"] if r["host"]["slab"] == 64 and r["host"]["jobs"] == 4]
    require(len(runs) == 1, "expected one four-worker sweep with 64-column slabs")
    run = runs[0]
    exact(single_run(record, log, run["host"], SHARED), run, "four-worker sweep")


def check_directory(folder: Path, geo: Path, target: str | None) -> None:
    if folder.resolve() == EVIDENCE.resolve():
        entries = checksums(folder/"SHA256SUMS")
        public = {f.name for f in folder.iterdir() if f.name != "SHA256SUMS"}
        exact(sorted(entries), sorted(public), "public evidence inventory")
        for file, value in entries.items():
            exact(digest((folder/file).read_bytes()), value, file)
    names = [target] if target else sorted(p.name.removesuffix(".manifest.json")
                                           for p in folder.glob("*.manifest.json"))
    require(bool(names), "no evidence manifests")
    for name in names:
        record = (folder/f"{name}.json").read_bytes()
        manifest = parse((folder/f"{name}.manifest.json").read_bytes())
        verify_execution(name, CASES[name], record, manifest, geo)
        print(f"PASS {name} {digest(record)} {parse(record)['result']}")
        if folder.resolve() == EVIDENCE.resolve() and name in {"high", "lower"}:
            check_sweep_log(record, manifest, (folder/f"{name}.slab64.txt").read_bytes())
            print(f"PASS {name} four workers, 64-column slabs, same result and matching log")
        chunks = folder/f"{name}.cuts.json"
        if chunks.exists():
            repeated = parse(chunks.read_bytes())
            require(repeated["mode"] == "chunks" and len(repeated["pieces"]) == 64,
                    "expected the 64-piece repeat")
            verify_execution(name, CASES[name], record, repeated, geo)
            print(f"PASS {name} shared program, 64 pieces, same result")


def main() -> None:
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--dir", type=Path, default=EVIDENCE, help="output directory from reproduce.py")
    p.add_argument("--case", choices=sorted(CASES))
    p.add_argument("--controls", action="store_true", help="build and compare the bounded controls")
    opt = p.parse_args()
    with tempfile.TemporaryDirectory() as work:
        temp = Path(work)
        source_check()
        original_source(temp)
        print(f"PASS sources {ORIGINAL} {SHARED}")
        geo = compile_one(HERE/"geometry.cpp", temp/"geometry")
        check_directory(opt.dir, geo, opt.case)
        if opt.controls:
            controls(temp, geo)
    print("Record checks complete. A full connectivity replay requires reproduce.py.")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, KeyError, TypeError, subprocess.CalledProcessError) as exc:
        sys.exit(f"verification rejected: {exc}")
