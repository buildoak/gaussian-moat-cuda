"""Keep every jump. Can the impala finish anywhere other than J or L?

Recompute just the eleventh piece out of 64 and ignore these two points
only while updating the best distance. Inputs for the other pieces and
the contact audit come from the ordinary run.
"""
import argparse
from pathlib import Path
import subprocess
import tempfile
from struct import pack

from cuts import ARCHIVE, PROGRESS, compare, read, strips, unpack
from one_edge import CASE, N, build_variant, modified
from receipts import single_run, verify_execution
from records import (EVIDENCE, HERE, MAXIMUM, checksums, compile_one, digest,
                     check_record, exact, original_bytes, parse, require)
from reproduce import create, encode, execute

INDEX = 10
J = (98423873, 849525442)
L = (J[0]+14, J[1]-2)
H = (J[0]+20, J[1]-4)
SKIP = (J, L)
RANGE = CASE.interval(INDEX, N)
FILE = "except-two.json"


def norm(p):
    return p[0]**2+p[1]**2


def run(directory, jobs, machine, tmp):
    """Search one piece, with the same cut locations as in the ordinary run."""
    first, end = RANGE
    require(1 <= jobs <= 512, "invalid worker count")
    for x, y in SKIP:
        require(first+6 <= x < end-6 and (CASE.inner+7)**2 < x*x+y*y <= CASE.outer**2,
                "the omitted value is not an interior point beyond the inner collar")
    binary, source = build_variant(tmp, True, SKIP)
    directory.mkdir(parents=True, exist_ok=True)
    require(not any(directory.iterdir()), "supply a fresh output directory")
    host = dict(machine=machine, jobs=jobs, slab=64, binary_sha256=digest(binary.read_bytes()))
    cmd = [*CASE.args(), "--jobs", str(jobs), "--slab", "64", "--progress", "8192",
           "--chunks", str(N), "--chunk", str(INDEX), "--save", str(directory/"masked.seam")]
    print("Source", source, "ignoring only", SKIP, flush=True)
    data, host = execute(binary, cmd, directory/"masked.log", host)
    create(directory/"masked.json", data)
    create(directory/"machine.json", encode(host))


def reconstruction(raw, source, farthest):
    """Require the exact same contact bytes, including all of their maxima."""
    body = raw[:8]+source.encode()+raw[72:216]+pack("<II", *farthest)+raw[224:-32]
    return body+bytes.fromhex(digest(body))


def proposal(directory, baseline, raw):
    source = modified(True, SKIP)[1]
    record = read(directory/"masked.json", 8192)
    machine = parse(read(directory/"machine.json", 2048))
    log = read(directory/"masked.log", 131072)
    receipt = read(directory/"masked.seam", 2**21)
    obj = parse(record)
    require(receipt == reconstruction(raw, source, obj["farthest"]),
            "a contact changed or more than the winner changed")
    return dict(schema="two-ends-v1", index=INDEX, ignored=SKIP,
                original_sha256=digest(baseline), cut_sha256=digest(receipt),
                record=obj, execution=single_run(record, log, machine, source),
                progress=log.decode("ascii"))


def check_piece(report, first, raw, tmp, geo):
    """Check the changed execution and let the native reader inspect its cut."""
    binary, source = build_variant(tmp, True, SKIP)
    row = report["record"]
    exact(row, {**first, "farthest": H, MAXIMUM: norm(H)}, "all counters and third prime")
    check_record(row, CASE, geo, RANGE)
    log = report["progress"].encode("ascii")
    require(all(PROGRESS.fullmatch(line) for line in log.splitlines()), "unexpected progress text")
    data = original_bytes(row)
    execution = report["execution"]
    exact(execution, single_run(data, log, execution["host"], source), "changed execution")
    receipt = reconstruction(raw, source, H)
    exact(report["cut_sha256"], digest(receipt), "reconstructed receipt")
    file = tmp/"check.seam"
    create(file, receipt)
    start, end = RANGE
    replayed = subprocess.check_output([str(binary), *CASE.args(), "--x-begin", str(start),
                                      "--x-end", str(end), "--merge", str(file)])
    require(replayed == data, "native reader rejected the reconstructed result")


def bound(pieces, masked, best_at_cut):
    """Every reachable point is reached locally or belongs to a marked contact group."""
    exact(len(pieces), N, "piece count")
    exact(masked["farthest"], H, "residual winner in piece 10")
    exact(masked[MAXIMUM], norm(H), "third squared radius")
    require(best_at_cut is not None and norm(best_at_cut) < norm(H), "a cut might matter")
    for i, piece in enumerate(pieces):
        row = piece["record"]
        if i == INDEX:
            exact(row["farthest"], J, "ordinary winner in piece 10")
        else:
            require(row[MAXIMUM] < norm(H), f"piece {i} might supply another finish")
    require(norm(H) < norm(L) < norm(J), "unordered squared radii")
    return norm(H)


def replay(opt, tmp):
    folder = opt.evidence
    table = checksums(folder/"SHA256SUMS")

    def fetch(name, cap):
        data = read(folder/name, cap)
        exact(digest(data), table[name], name)
        return data

    baseline = fetch("k40.json", 8192)
    manifest = parse(fetch("k40.manifest.json", 2**21))
    pieces = manifest["pieces"]
    exact(len(pieces), N, "64 pieces needed")
    geo = compile_one(HERE/"geometry.cpp", tmp/"geometry")
    verify_execution("k40", CASE, baseline, manifest, geo)
    receipts = unpack(fetch(ARCHIVE, 32*2**20), CASE, pieces)
    old = receipts[INDEX]
    if opt.collect:
        report = proposal(opt.collect, baseline, old)
    else:
        report = parse(fetch(FILE, 2**18))
    exact(report["schema"], "two-ends-v1", "version")
    exact(report["original_sha256"], digest(baseline), "ordinary run")
    exact(report["index"], INDEX, "changed piece")
    exact(report["ignored"], SKIP, "ignored coordinates")
    check_piece(report, pieces[INDEX]["record"], old, tmp, geo)
    print("Piece 10, omitting J and L only from the maximum. Winner", H, flush=True)
    marked = compare(strips(CASE, pieces, receipts, opt.verbose), manifest, parse(baseline))
    m = bound(pieces, report["record"], marked)
    print("Best inner-connected group at a cut", marked)
    print("Except J and L, the greatest reported squared radius is", m)
    print("The bound depends on the interiors of the sweeps. Check the walks separately.")
    if opt.collect:
        create(opt.collect/FILE, encode(report))


def main():
    p = argparse.ArgumentParser(description=__doc__)
    choice = p.add_mutually_exclusive_group()
    choice.add_argument("--run", type=Path, help="repeat the search in piece 10")
    choice.add_argument("--collect", type=Path, help="audit and save a report for a new run")
    p.add_argument("--evidence", type=Path, default=EVIDENCE)
    p.add_argument("--machine", default="local")
    p.add_argument("--jobs", type=int, default=1)
    p.add_argument("--verbose", action="store_true")
    opt = p.parse_args()
    with tempfile.TemporaryDirectory() as directory:
        tmp = Path(directory)
        if opt.run:
            run(opt.run.resolve(), opt.jobs, opt.machine, tmp)
        else:
            replay(opt, tmp)


if __name__ == "__main__":
    main()
