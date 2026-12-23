# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Replay a complete set of 64 receipts, optionally also by independent pairwise joins."""
from __future__ import annotations

import argparse
from io import BytesIO
import lzma
from math import isqrt
from pathlib import Path
import re
import subprocess
import sys
import tarfile
import tempfile

from join40 import join, packet
from receipts import header, verify_execution
from records import (CASES, EVIDENCE, HERE, MAXIMUM, SHARED, build, checksums, compile_one,
                     digest, exact, parse, read_timing, require)

MIB = 1024**2
PROGRESS = re.compile(rb"slabs=\d+ next_x=\d+ sites=\d+ vertices=\d+ max_norm2=\d+ "
                      rb"elapsed_s=\d+\.\d{3} million_sites_s=\d+\.\d{3} "
                      rb"cpu_s=\d+\.\d{3} peak_MiB=\d+\.\d{3}")


def read(path, cap):
    require(path.is_file() and not path.is_symlink() and path.stat().st_size <= cap,
            f"missing or oversized file {path.name}")
    return path.read_bytes()


def bundle(folder, count):
    """A standard USTAR file with fixed headers. No filenames or times from the host."""
    buf = BytesIO()
    with tarfile.open(fileobj=buf, mode="w", format=tarfile.USTAR_FORMAT) as archive:
        for i in range(count):
            for ext in ("seam", "log"):
                name = f"{i:03d}.{ext}"
                data = read(folder/name, 2*MIB)
                info = tarfile.TarInfo(name)
                info.size = len(data)
                archive.addfile(info, BytesIO(data))
    return lzma.compress(buf.getvalue(), format=lzma.FORMAT_XZ, preset=6)


def unpack(data, case, pieces):
    """Read exactly two members per piece in order. No extraction or path lookups."""
    decoder = lzma.LZMADecompressor(format=lzma.FORMAT_XZ, memlimit=64*MIB)
    raw = decoder.decompress(data, max_length=64*MIB)
    require(decoder.eof and not decoder.unused_data, "short, oversized or concatenated XZ")
    offset = 0

    def take(name):
        nonlocal offset
        block = raw[offset:offset+tarfile.BLOCKSIZE]
        meta = tarfile.TarInfo(name)
        meta.size = tarfile.TarInfo.frombuf(block, "ascii", "strict").size
        require(0 < meta.size <= 2*MIB and block == meta.tobuf(tarfile.USTAR_FORMAT),
                f"unexpected tar member, wanted {name}")
        start = offset+len(block)
        stop = start+meta.size
        offset = stop + (-meta.size % tarfile.BLOCKSIZE)
        require(offset <= len(raw) and not any(raw[stop:offset]), "short member or bad padding")
        return raw[start:stop]

    receipts = []
    for i, piece in enumerate(pieces):
        exact(piece["index"], i, "piece number")
        record, run = piece["record"], piece["run"]
        receipt = take(f"{i:03d}.seam")
        exact(digest(receipt), piece["receipt_sha256"], f"receipt {i}")
        header(case, *case.interval(i, len(pieces)), receipt, record)
        receipts.append(receipt)
        log = take(f"{i:03d}.log")
        exact(digest(log), run["log_sha256"], f"log {i}")
        require(all(PROGRESS.fullmatch(line) for line in log.splitlines()), "unexpected log text")
        exact(read_timing(log, record, run["host"]), run["resources"], f"timing {i}")
    end = offset+2*tarfile.BLOCKSIZE
    require(len(raw) == end+(-end % tarfile.RECORDSIZE) and not any(raw[offset:]),
            "unexpected tar trailer")
    return receipts


def native(binary, case, receipts, record, folder):
    args = [str(binary), *case.args()]
    for i, receipt in enumerate(receipts):
        path = folder/f"{i:03d}.seam"
        with path.open("xb") as out:
            out.write(receipt)
        args.extend(["--merge", str(path)])
    require(subprocess.check_output(args) == record, "native merge changed the record")


def norm(p):
    return p[0]**2+p[1]**2 if p else 0


def rank(p):
    return (norm(p), -p[0], -p[1]) if p else (0, 0, 0)


def width(p, case):
    n = norm(p)
    return isqrt(n+case.k+isqrt(4*n*case.k))-case.inner


def strips(case, pieces, receipts, verbose=False):
    """No component may join two different seams in this calculation."""
    previous = right = None
    cuts = []
    if verbose:
        print("Cut, new edges, successful unions, best site in the contact groups before and after")
    for i, (piece, raw) in enumerate(zip(pieces, receipts, strict=True)):
        row = piece["record"]
        bounds = case.interval(i, len(pieces))
        a, b = (packet(raw, case, bounds, SHARED, side, row) for side in ("left", "right"))
        # A group retains the same unique maximizing site on either projection.
        seen = {tuple(g[:2]) for g in a["groups"]}
        require(seen.isdisjoint(tuple(g[:2]) for g in b["groups"]),
                f"piece {i} spans both strips, independent joins are invalid")
        if i:
            link = join(case, previous, row, right, a)
            top = link["max_reached_at_seam"]
            prior = max((g[:2] for face in (right, a) for g in face["groups"] if g[2]),
                        key=rank, default=None)
            require(rank(top) >= rank(prior), "lost an inner mark")
            cuts.append(dict(link, prior=prior, improved=norm(top) > norm(prior),
                             below_both=norm(top) < min(previous[MAXIMUM], row[MAXIMUM])))
            if verbose:
                print(f"{i-1:03d}/{i:03d}", link["seam_edges"], link["seam_unions"],
                      prior, "->", top, flush=True)
        previous, right = row, b
    return cuts


def compare(cuts, manifest, merged):
    rows = [p["record"] for p in manifest["pieces"]]
    require(len(rows) >= 2 and len(cuts)+1 == len(rows), "incomplete seam list")
    for key in ("seam_edges", "seam_unions"):
        exact(sum(c[key] for c in cuts), manifest[key], key)
    exact(sum(r["edges"] for r in rows)+manifest["seam_edges"], merged["edges"], "all edges")
    exact(sum(r["components"] for r in rows)-manifest["seam_unions"],
          merged["components"], "all components")
    top = max((c["max_reached_at_seam"] for c in cuts), key=rank)
    winner = max([top, *(r["farthest"] for r in rows)], key=rank)
    exact(winner, merged["farthest"], "global maximum")
    exact(norm(winner), merged[MAXIMUM], "maximum norm")
    return top


def describe(cuts, top, case):
    for key in ("contact_sites", "contact_groups"):
        print(key, sum(sum(c[key]) for c in cuts))
    for key in ("seam_edges", "seam_unions"):
        print(key, sum(c[key] for c in cuts))
    print("Seams where joining extends the reach among groups on that seam",
          sum(c["improved"] for c in cuts))
    print("Seams whose reached groups fall short of both adjacent piece maxima",
          sum(c["below_both"] for c in cuts))
    gains = [(width(c["max_reached_at_seam"], case)-width(c["prior"], case), i)
             for i, c in enumerate(cuts) if c["improved"] and c["prior"]]
    if gains:
        gain, i = max(gains)
        a, b = cuts[i]["prior"], cuts[i]["max_reached_at_seam"]
        print(f"Largest increase in integer width at cut {i:03d}/{i+1:03d}",
              gain, "from", a, width(a, case), "to", b, width(b, case))
    if top:
        i = next(i for i, c in enumerate(cuts) if c["max_reached_at_seam"] == top)
        print(f"Farthest point of a reached seam group at cut {i:03d}/{i+1:03d}",
              top, "norm", norm(top), "width", width(top, case))


def run(opt, folder):
    name, case = opt.case, CASES[opt.case]
    archive = f"{name}-cuts.tar.xz"
    # The K36 single-run manifests and results retain their original filenames.
    # The repeat used different cuts. It must still produce the same result file.
    public = opt.evidence.resolve() == EVIDENCE.resolve()
    cuts_file = f"{name}.cuts.json"
    filename = (cuts_file if case.k == 36 and (public or (opt.evidence/cuts_file).exists())
                else f"{name}.manifest.json")
    raw = read(opt.evidence/f"{name}.json", MIB)
    index = read(opt.evidence/filename, 2*MIB)
    manifest = parse(index)
    require(manifest["mode"] == "chunks" and len(manifest["pieces"]) == 64, "need 64 receipts")
    geo = compile_one(HERE/"geometry.cpp", folder/"geometry")
    verify_execution(name, case, raw, manifest, geo)
    path = opt.archive or opt.evidence/archive
    data = bundle(opt.pack, 64) if opt.pack else read(path, 64*MIB)
    if public:
        hashes = checksums(EVIDENCE/"SHA256SUMS")
        exact(digest(index), hashes[filename], "manifest hash")
        exact(digest(raw), hashes[f"{name}.json"], "record hash")
        if not opt.archive:
            exact(digest(data), hashes[archive], "archive hash")
    receipts = unpack(data, case, manifest["pieces"])
    print(f"PASS {name} · 64 receipts and logs", len(data), "bytes", digest(data), flush=True)
    native(build(folder, case.k), case, receipts, raw, folder)
    print("PASS native merge", digest(raw), flush=True)
    if opt.python:
        cuts = strips(case, manifest["pieces"], receipts, opt.verbose)
        describe(cuts, compare(cuts, manifest, parse(raw)), case)
        if public:
            # These comparisons concern one cut at a time, and the sites
            # of all the groups touching it. The global maximum can stay put.
            counts = {
                "high": (461967, 78784, 206925, 52875, 28, 61),
                "lower": (964964, 158238, 430794, 107012, 26, 62),
                "k40": (6809658, 1147330, 3319251, 797934, 26, 63),
            }
            sites, groups, edges, unions, grew, below = counts[name]
            exact(sum(sum(c["contact_sites"]) for c in cuts), sites, "contact sites")
            exact(sum(sum(c["contact_groups"]) for c in cuts), groups, "contact groups")
            exact(sum(c["seam_edges"] for c in cuts), edges, "edges across cuts")
            exact(sum(c["seam_unions"] for c in cuts), unions, "unions across cuts")
            exact(sum(c["improved"] for c in cuts), grew, "joins extending reach")
            exact(sum(c["below_both"] for c in cuts), below, "local maxima")
            if name == "high":
                exact(manifest["pieces"][61]["record"]["x_begin"], 53927534, "line in D.4.1")
                exact(cuts[60]["prior"], [53927389, 59093356], "before joining pieces 60 and 61")
                exact(cuts[60]["max_reached_at_seam"], [53927703, 59097070], "target in D.4.1")
        print("PASS 63 independent joins")
    if opt.pack:
        with path.open("xb") as out:
            out.write(data)
    print("The interiors still depend on the 64 original searches.")


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--case", choices=("high", "lower", "k40"), default="k40")
    p.add_argument("--evidence", type=Path, default=EVIDENCE, help="record and manifest directory")
    p.add_argument("--archive", type=Path, help="alternate input or, with --pack, new output file")
    p.add_argument("--pack", type=Path, help="make the archive from the original receipt directory")
    p.add_argument("--python", action="store_true", help="also check every seam using Python")
    p.add_argument("--verbose", action="store_true", help="print one row per seam with --python")
    opt = p.parse_args()
    if opt.pack and not opt.archive:
        p.error("--pack requires an explicit --archive destination")
    if opt.verbose and not opt.python:
        p.error("--verbose needs --python")
    with tempfile.TemporaryDirectory() as work:
        run(opt, Path(work))


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, KeyError, TypeError, subprocess.CalledProcessError,
            lzma.LZMAError, tarfile.TarError) as exc:
        sys.exit(f"cuts rejected: {exc}")
