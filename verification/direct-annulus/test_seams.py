# /// script
# dependencies = []
# requires-python = ">=3.10"
# ///
"""Test exact partitions, overlaps, nested reductions and hostile receipt changes."""
from __future__ import annotations
import argparse
from hashlib import sha256
import json
from math import isqrt
from pathlib import Path
import struct
import subprocess
import tempfile


def insist(ok: bool, message: str) -> None:
    if not ok:
        raise RuntimeError(message)


def run(exe: str, arguments: list[object], expect: bool = True) -> bytes:
    command = [exe, *map(str, arguments)]
    p = subprocess.run(command, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    if expect:
        insist(p.returncode == 0, repr(command) + " " + p.stderr.decode())
        json.loads(p.stdout)
    else:
        insist(p.returncode == 1 and p.stdout == b"" and b"failed:" in p.stderr,
               "expected clean rejection " + repr(command))
    return p.stdout


def inspect(path: Path) -> bytes:
    data = path.read_bytes()
    payload = data[:-32]
    digest = sha256(payload).digest()
    source = sha256(b"".join(Path(n).read_bytes() for n in
                              ("direct.cpp", "seam.hpp", "sha256.hpp"))).hexdigest()
    insist(data[-32:] == digest, "wrong SHA-256 trailer")
    insist(data[:72] == b"GMSEAM01" + source.encode(), "version/source hash mismatch")
    return payload


def merge(files: list[Path]) -> list[object]:
    return [arg for path in files for arg in ("--merge", path)]


def partial(a: int, b: int) -> list[object]:
    return ["--x-begin", a, "--x-end", b]


def check(exe: str, a: int, b: int, num: int, jobs: int, xbounds: tuple[int, int] | None = None) -> None:
    with tempfile.TemporaryDirectory(dir=".") as name:
        d = Path(name)
        base: list[object] = ["--inner", a, "--outer", b, "--cutoff", 4096]
        first, stop = xbounds or (0, 1 + isqrt(b*b//2))
        marks = [first + (stop-first)*j//num for j in range(num+1)]
        span = partial(first, stop)
        master = d/"full.seam"
        normal = run(exe, base+span+["--slab", 32, "--jobs", jobs, "--save", master])
        insist(json.loads(normal)["scope"] == ("SLICE" if xbounds else "FULL"), "bad scope")
        saved = inspect(master)
        pieces = []
        for j in range(num):
            path = d/f"{j}.seam"
            pieces.append(path)
            subset = partial(marks[j], marks[j+1]) if xbounds else ["--chunks", num, "--chunk", j]
            data = run(exe, base+subset+["--slab", 7+(j*17)%29, "--jobs", jobs, "--save", path])
            rec = json.loads(data)
            insist((rec["x_begin"], rec["x_end"]) == (marks[j], marks[j+1]), "wrong partition")
            insist(rec["result"] == "SLICE_ONLY" and rec["nested"] == [], "promoted partial result")
            inspect(path)
        merged = d/"merged.seam"
        combined = run(exe, base+span+merge(pieces)+["--save", merged])
        insist(combined == normal, "sharded JSON differs from monolithic run")
        insist(inspect(merged) == saved, "boundary partition depends on sharding")
        n = num//2
        left = d/"prefix.seam"
        run(exe, base+partial(first, marks[n])+merge(pieces[:n])+["--save", left])
        replay = run(exe, base+span+merge([left, *pieces[n:]]))
        insist(replay == normal, "hierarchical output differs")
        for broken in (pieces[:-1], pieces[1:], pieces[::-1], [pieces[0], *pieces],
                       [pieces[0], *pieces[2:]], [left, *pieces[n-1:]]):
            run(exe, base+span+merge(broken), False)
        run(exe, base+span+merge([master])+["--save", master], False)
        insist(inspect(master) == saved, "duplicate save changed original")
        run(exe, ["--inner", a, "--outer", b, "--cutoff", 4097]+span+merge(pieces), False)
        run(exe, base+["--chunks", num, "--chunk", num, "--save", d/"bad"], False)
        run(exe, base+["--chunks", num, "--chunk", 0], False)
        run(exe, base+span+["--chunks", num, "--chunk", 0, "--save", d/"bad"], False)
        tampered = d/"tampered"
        original = pieces[0].read_bytes()
        for illegal in (original[:-1], original+b"x", b"", bytes([original[0]^1])+original[1:]):
            tampered.write_bytes(illegal)
            run(exe, base+span+merge([tampered, *pieces[1:]]), False)
        # Even with a new, internally consistent digest, a header, lattice
        # count, source, cut count, or regenerated exterior-site edit fails.
        payload = inspect(pieces[0])
        root_count = struct.unpack_from("<I",payload,224)[0]
        first_cut = 228 + root_count*9
        for offset in (1, 9, 72, 76, 80, 84, 88, 92, 96, 224, first_cut, first_cut+4):
            changed = bytearray(payload)
            changed[offset] ^= 1
            tampered.write_bytes(changed+sha256(changed).digest())
            run(exe, base+span+merge([tampered, *pieces[1:]]), False)
        print(f"PASS {a}..{b} x=[{first},{stop}) pieces={num} seam={master.stat().st_size} bytes",
              f"JSON_SHA256={sha256(normal).hexdigest()}")


def main() -> None:
    p = argparse.ArgumentParser()
    p.add_argument("--k", type=int, choices=[36, 40], required=True)
    p.add_argument("--jobs", type=int, default=1)
    p.add_argument("--large", action="store_true")
    opt = p.parse_args()
    exe = f"./direct{opt.k}"
    check(exe, 13, 170, 16, opt.jobs)
    check(exe, 981, 1948, 16, opt.jobs)
    if opt.large:
        if opt.k == 40:
            check(exe, 855000001, 855262145, 4, opt.jobs, (400000000, 400000256))
        else:
            check(exe, 80000000, 80015790, 4, opt.jobs, (20000000, 20006144))


if __name__ == "__main__":
    main()
