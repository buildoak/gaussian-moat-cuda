# /// script
# requires-python = ">=3.9"
# dependencies = []
# ///
"""Build the Lean checker from source, test negative controls and run island.cut."""

from argparse import ArgumentParser
from hashlib import sha256
from math import isqrt
import os
from pathlib import Path
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory

FORMAL = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(FORMAL))
from check import index, inspect, require  # noqa: E402

CUT = FORMAL.parent / "verification" / "island" / "island.cut"
DIGEST = "57a96cb69818be2548144b3b4622de814bc79b08cc9ea4db8128d33bbb75d5e3"


def build(base):
    """Use the same theorem and axiom checks as formal/check.py."""
    version = subprocess.check_output(["lean", "--version"], cwd=FORMAL, text=True).strip()
    pinned = (FORMAL / "lean-toolchain").read_text().strip().split(":v")[-1]
    require(f"version {pinned}," in version, f"expected Lean {pinned}, got {version}")
    print(version, flush=True)
    env = dict(os.environ, LEAN_PATH=str(base))
    objects = {}

    def compile_file(rel):
        if rel in objects:
            return
        body = (FORMAL / rel).read_text(encoding="utf-8")
        deps, names = index(body)
        for dep in deps:
            if dep != "Std":
                compile_file(Path(dep.replace(".", "/") + ".lean"))
        src = base / rel
        src.parent.mkdir(exist_ok=True, parents=True)
        src.write_text(body + "\n" + "".join("#print axioms " + n + "\n" for n, _ in names),
                       encoding="utf-8")
        c, obj = src.with_suffix(".c"), src.with_suffix(".o")
        cmd = ["lean", f"--root={base}", "--trust=0", "-j1", "-DwarningAsError=true",
               "-o", src.with_suffix(".olean"), "-c", c, src]
        result = subprocess.run(cmd, cwd=FORMAL, env=env, stdout=subprocess.PIPE, text=True)
        if result.returncode:
            print(result.stdout)
            result.check_returncode()
        inspect(result.stdout, names)
        subprocess.run(["leanc", "-O2", "-DNDEBUG", "-c", c, "-o", obj],
                       cwd=FORMAL, env=env, check=True)
        objects[rel] = obj
        print(f"Built {rel} ({len(names)} theorems)", flush=True)

    compile_file(Path("island/Main.lean"))
    binary = base / "island-check"
    subprocess.run(["leanc", "-O2", "-DNDEBUG", "-o", binary, *objects.values()],
                   cwd=FORMAL, env=env, check=True)
    return binary


def remove_axis_prime(data):
    """Toggle just (0,66899419) by tracing a spur, one square and the reverse spur."""
    first = 66_899_419
    for p in (first, first + 4):
        require(p % 4 == 3 and all(p % d for d in range(2, isqrt(p) + 1)),
                "expected two axis primes")
    header, payload = data.split(b"\n", 1)
    x, y, steps = map(int, header.split()[1:])
    require(steps % 4 == 0 and y > first, "unexpected starting corner or length")
    spur = [2] * x + [3] * (y - first)
    extra = spur + [0, 1, 2, 3] + [d ^ 2 for d in reversed(spur)]
    packed = bytearray((len(extra) + 3) // 4)
    for i, d in enumerate(extra):
        packed[i // 4] |= d << (2 * (i % 4))
    return f"gaussian-cut-v1 {x} {y} {steps + len(extra)}\n".encode() + payload + packed


def controls(binary, data, base):
    def reject(name, payload, status, message):
        src = base / f"{name}.cut"
        src.write_bytes(payload)
        result = subprocess.run([binary, src], text=True, capture_output=True)
        log = result.stdout + result.stderr
        require(result.returncode == status and message in log,
                f"{name} returned {result.returncode}\n{log}")
        if status == 1:
            require("TileOp.IslandCheck.check = false" in log, f"{name} missed the test")
        print(f"Rejected {name} (exit {status})", flush=True)

    reject("trailing-byte", data + b"\x00", 2, "incorrect payload length")
    reject("open", b"gaussian-cut-v1 40589 66869520 4\n\x00", 2, "open outline")
    reject("seed-only", b"gaussian-cut-v1 40589 66869520 4\n\xe4", 1, "intervals=1 area=1")
    reject("missing-seed", b"gaussian-cut-v1 40590 66869520 4\n\xe4", 1, "intervals=1 area=1")
    reject("axis-hole", remove_axis_prime(data), 1, "intervals=829876 area=5391421280")


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--save", type=Path, help="also keep the executable at a new path")
    args = parser.parse_args()
    data = CUT.read_bytes()
    require(sha256(data).hexdigest() == DIGEST, "island.cut digest mismatch")
    print("island.cut SHA-256", DIGEST, flush=True)
    with TemporaryDirectory(prefix="lean-island-") as tmp:
        base = Path(tmp).resolve()
        binary = build(base)
        controls(binary, data, base)
        # Check the same bytes whose hash was printed, even if the input changes during the build.
        source = base / "island.cut"
        source.write_bytes(data)
        print("Running the complete drawing", flush=True)
        run = subprocess.run([binary, source], stdout=subprocess.PIPE, text=True)
        print(run.stdout, end="", flush=True)
        run.check_returncode()
        require("columns=107865 intervals=829875 area=5391421281" in run.stdout and
                "TileOp.IslandCheck.check = true" in run.stdout, "unexpected checker result")
        if args.save is not None:
            with binary.open("rb") as src, args.save.open("xb") as dest:
                shutil.copyfileobj(src, dest)
            shutil.copymode(binary, args.save)


if __name__ == "__main__":
    main()
