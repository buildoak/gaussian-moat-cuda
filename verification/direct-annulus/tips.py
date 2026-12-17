"""An upper bound from one annulus near a reported endpoint.

The only inputs from the preprint are two coordinates for each run.
They suggest a place to stop. There is no imported path or separator.
"""
import argparse
from math import isqrt
from pathlib import Path
import os
import subprocess
import tempfile

from cuts import PROGRESS
from receipts import single_run
from records import (Case, EVIDENCE, HERE, MAXIMUM, SOURCE, check_record,
                     checksums, compile_one, digest, exact, limit, original_bytes,
                     parse, require, source_check)
from reproduce import create, encode, execute

TIPS = {34: (3587889, 24023000), 36: (33129139, 58086090)}
WIDTHS = {34: 262144, 36: 262144}


def norm(tip):
    return tip[0]**2+tip[1]**2


def geometry(k, width):
    n = norm(TIPS[k])
    outer = isqrt(n+k+isqrt(4*n*k))+1
    require(limit(k, outer-1) <= n < limit(k, outer), "not the first possible exclusion")
    require(12 < width <= 262144, "invalid width")
    return Case(k, outer-width, outer)


def generate():
    """Use the same six contact columns at 34. The extra column adds no edges."""
    source_check()
    files = {name: (HERE/name).read_bytes() for name in SOURCE}
    code = files["direct.cpp"]
    for old, new in [
        ("K = 36 or 40", "K = 34, 36 or 40"),
        ("k_sq == 36 || k_sq == 40", "k_sq == 34 || k_sq == 36 || k_sq == 40"),
        ("distances are 36 and 40", "distances are 34, 36 and 40"),
        ("width_cap = k_sq == 36 ? 65536 : 262144", "width_cap = 262144"),
        ("width = k_sq == 36 ? 512 : 32", "width = 64"),
        ("constexpr u32 reach = 6;", "constexpr u32 reach = 6;\n"
         "constexpr u32 step_cap = k_sq == 34 ? 5 : 6;"),
        ("if (dx > reach) return;", "if (dx > step_cap) return;"),
        ("it->y+reach>=y", "it->y+step_cap>=y"),
    ]:
        exact(code.count(old.encode()), 1, old)
        code = code.replace(old.encode(), new.encode())
    files["direct.cpp"] = code
    tag = digest(b"".join(files.values()))
    for name in ("build.sh", "test.sh"):
        files[name] = (HERE/name).read_bytes().replace(b"36|40", b"34|36|40")
    files["test_direct.cpp"] = (HERE/"test_direct.cpp").read_bytes()
    return files, tag


def prepare(folder):
    files, tag = generate()
    folder.mkdir(parents=True, exist_ok=True)
    for key, data in files.items():
        create(folder/key, data)
    return tag


def compile_program(folder, k):
    tag = prepare(folder)
    answer = subprocess.check_output(["sh", "build.sh", str(k)], cwd=folder, text=True)
    exact(answer.strip(), f"Source SHA-256 {tag}", "source identity")
    return folder/f"direct{k}"


def run(binary, case, folder, jobs, machine):
    require(1 <= jobs <= 512, "invalid worker count")
    folder.mkdir(parents=True, exist_ok=True)
    require(not any(folder.iterdir()), "use a new output directory")
    host = dict(machine=machine, jobs=jobs, slab=64, binary_sha256=digest(binary.read_bytes()))
    host["compiler"] = subprocess.check_output(
        [os.environ.get("CXX", "c++"), "--version"], text=True).splitlines()[0]
    cmd = [*case.args(), "--jobs", str(jobs), "--slab", "64", "--progress", "8192"]
    print("Scanning", *cmd, flush=True)
    record, machine = execute(binary, cmd, folder/"result.log", host)
    create(folder/"result.json", record)
    create(folder/"machine.json", encode(machine))


def report(folder, case):
    row = (folder/"result.json").read_bytes()
    log = (folder/"result.log").read_bytes()
    run = single_run(row, log, parse((folder/"machine.json").read_bytes()), generate()[1])
    return {"schema": "endpoint-annulus-v1", "proposal": list(TIPS[case.k]),
            "record": parse(row), "execution": run, "progress": log.decode("ascii")}


def verify(info, case, geo):
    exact(sorted(info), ["execution", "progress", "proposal", "record", "schema"], "report fields")
    exact(info["schema"], "endpoint-annulus-v1", "report version")
    exact(info["proposal"], TIPS[case.k], "proposed endpoint")
    obj, run = info["record"], info["execution"]
    check_record(obj, case, geo)
    raw = info["progress"].encode("ascii")
    require(all(PROGRESS.fullmatch(line) for line in raw.splitlines()), "unexpected log content")
    exact(run, single_run(original_bytes(obj), raw, run["host"], generate()[1]), "execution")
    n = norm(info["proposal"])
    m = obj[MAXIMUM]
    print(f"K = {case.k}   {case.inner:,} to {case.outer:,}   {obj['lattice_sites']:,} sites")
    print("Farthest retained site connected to the inner collar", obj["farthest"], "norm", m)
    if m < limit(case.k, case.outer):
        print("Upper bound on squared radius from zero, conditional on this scan", m)
        print("Difference from the proposed norm", m-n)
    else:
        print("Inconclusive. A retained component connects the two collars.")
    return m


def meets(info, case, upper):
    """Check the numerical premise used with a separate proof of arrival."""
    n = norm(TIPS[case.k])
    exact(upper, n, "attained lower bound and recorded upper bound")
    exact(info["record"]["farthest"], TIPS[case.k], "endpoint coordinates")
    require(n < limit(case.k, case.outer), "the endpoint reaches the outer collar")


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--k", type=int, choices=TIPS)
    p.add_argument("--width", type=int, help="try a different width with --run or --collect")
    group = p.add_mutually_exclusive_group()
    group.add_argument("--sources", type=Path, help="write the C++ sources and build scripts")
    group.add_argument("--run", type=Path, help="perform an entire scan")
    group.add_argument("--collect", type=Path, help="check a fresh result and save the report")
    p.add_argument("--jobs", type=int, default=1)
    p.add_argument("--machine", default="local")
    p.add_argument("--match-tip", action="store_true",
                   help="also require exclusion and equality with the proposed squared norm")
    opt = p.parse_args()
    if opt.sources:
        print("Source SHA-256", prepare(opt.sources))
        return
    folder = opt.run or opt.collect
    if folder and opt.k is None or opt.width is not None and not folder:
        p.error("a scan or collection takes --k and optionally --width")
    with tempfile.TemporaryDirectory() as tmp:
        temp = Path(tmp)
        geo = compile_one(HERE/"geometry.cpp", temp/"geometry")
        for k in ([opt.k] if opt.k else TIPS):
            case = geometry(k, opt.width if opt.width is not None else WIDTHS[k])
            name = f"tip{k}.json"
            if opt.run:
                run(compile_program(temp, k), case, folder, opt.jobs, opt.machine)
            if folder:
                info = report(folder, case)
            else:
                blob = (EVIDENCE/name).read_bytes()
                exact(digest(blob), checksums(EVIDENCE/"SHA256SUMS")[name], name)
                info = parse(blob)
            upper = verify(info, case, geo)
            if opt.match_tip:
                meets(info, case, upper)
            if folder:
                create(folder/name, encode(info))
    print("For membership, check the independent walk from 1+i in origin-walk/.")


if __name__ == "__main__":
    main()
