# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Verify the compact paths from J. Tinsman, doi:10.5281/zenodo.24600452."""

import argparse
import hashlib
import json
import math
from pathlib import Path
import re
import struct
import subprocess
import sys
import tempfile
import zipfile

DOI = "10.5281/zenodo.24600452"
INDEX = "CONTENTS_SHA256.txt"
SMALL = "path_compact_r20-r36.zip"
LARGE = "path_compact_r40.zip"
MANIFEST = "path/r40/pieces.json"
# File sizes and SHA-256 from the record. Pin these before parsing any archive.
FILES = {
    INDEX: (26757, "63e914980622b1260b03cfd2525fea1bf02f0cf794e2566e11c94d5aea3bf0e8"),
    SMALL: (31528975, "5daf3f9f8651866961f753e5b3e425cc4ea10612d01bd182c5e70441a0da85a9"),
    LARGE: (388253547, "f9ea56f9e29e55c01753ce416f47ea540c035a3a85e5f0a89c56e1fe26426c92"),
}
# Final point, count including both ends, canonical SHA-256 from PATH_CERTIFICATES.md.
# The K=40 digest here is for the piece manifest. Also hash the joined path below.
CLAIMS = {
    20: (
        [120510, 57857],
        61694,
        "58513e9aa84d5ce1465bf6af34bf39c40b6ff2f901ac048ecc30a424f5951bd6",
    ),
    26: (
        [943460, 376039],
        432432,
        "8ab4671965c68a6bfbef74ee83ca0c9e4d4feb3cd32cb2ae72090f4b487627d9",
    ),
    32: (
        [2106442, 1879505],
        1146744,
        "a4a53f0b4c453114ca065b54d0c10a18007f58ed8a2119dbd6ac8bdecb8a0189",
    ),
    34: (
        [24023000, 3587889],
        14286845,
        "7543f9a5b1d913948f8d4a6f122d463727424a8e2bcf685730687644aa81c182",
    ),
    36: (
        [58086090, 33129139],
        31193633,
        "cdd423da4c1c40278fbd925a84919e84a5c9bbf8808682504917feb9b397675d",
    ),
    40: (
        [825296609, 125815370],
        550562823,
        "e6eef014fd7e0d7bfab33acccd97b030e30fe6117a3d0bd6b0f2db195854d164",
    ),
}


def require(ok, message):
    if not ok:
        raise ValueError(message)


def digest(src, dst=None):
    sha = hashlib.sha256()
    while chunk := src.read(1 << 20):
        sha.update(chunk)
        if dst is not None:
            dst.write(chunk)
    return sha.hexdigest()


def pinned(root, name):
    size, expected = FILES[name]
    path = root / name
    require(path.is_file() and path.stat().st_size == size, name + " size")
    with path.open("rb") as src:
        require(digest(src) == expected, name + " digest")
    return path


def member_names(z, expected):
    require(sorted(z.namelist()) == sorted(expected), "unexpected or duplicate ZIP entries")


def npy_header(src, pattern):
    """The four literal NPY 1.0 header forms in this record. No code evaluation."""
    require(src.read(10) == b"\x93NUMPY\x01\x00v\x00", "NPY signature or length")
    found = re.fullmatch(pattern + r", } *\n", src.read(118).decode("ascii"))
    require(found, "NPY dtype, storage order or dimensions")
    return found


def layout(dtype, shape):
    return r"{'descr': '" + dtype + r"', 'fortran_order': False, 'shape': \(" + shape + r"\)"


def small_array(z, key, pattern, item_bytes):
    name = key + ".npy"
    with z.open(name) as src:
        h = npy_header(src, pattern)
        length = int(h[1]) if h.groups() else 1
        require(length <= (256 if key == "offsets" else 4096), "array length")
        size = item_bytes * length
        data = src.read(size + 1)
        require(len(data) == size, name + " payload length")
        return data


def norm(p):
    return p[0] ** 2 + p[1] ** 2


def prepare(z, k, start, target, count, sha, dest):
    """Turn one pinned NPZ into a small header and one byte per jump."""
    member_names(z, ["start.npy", "offsets.npy", "metadata.npy", "steps.npy"])
    raw = small_array(z, "metadata", layout(r"<U([1-9]\d{0,3})", ""), 4)
    m = json.loads(raw.decode("utf-32-le"))
    expected = dict(
        kind="gaussian_prime_path",
        format_version=1,
        form="compact",
        target_sq=k,
        coord_dtype="uint32",
        start=start,
        target=target,
        n_primes=count,
        sha256_canonical_text=sha,
    )
    for key, value in expected.items():
        require(m[key] == value and type(m[key]) is type(value), "metadata " + key)
    require(math.isfinite(m["target_radius"]), "missing display radius")
    first = list(struct.unpack("<II", small_array(z, "start", layout("<u4", "2,"), 8)))
    require(first == start, "start array")
    raw = small_array(z, "offsets", layout(r"\|i1", r"([1-9]\d{0,2}), 2"), 2)
    table = list(struct.unpack(f"{len(raw)}b", raw))

    cap = norm(CLAIMS[k][0])
    fields = [k, count, len(table) // 2, cap, *start, *target, *table]
    dest.write((" ".join(map(str, fields)) + "\n").encode("ascii"))
    require(1 <= count <= 216000000, "point count")
    require(z.getinfo("steps.npy").file_size == 128 + count - 1, "steps length")
    with z.open("steps.npy") as src:
        npy_header(src, layout(r"\|u1", f"{count - 1},"))
        rest = count - 1
        while chunk := src.read(1 << 20):
            rest -= len(chunk)
            dest.write(chunk)
        require(rest == 0, "step payload")
    dest.seek(0)


def arithmetic(binary, src, start, count, sha, joined, first):
    """Run original integer checker and regenerate SHA-256 from canonical ASCII."""
    piece = hashlib.sha256()
    with subprocess.Popen([binary], stdin=src, stdout=subprocess.PIPE, stderr=subprocess.PIPE) as p:
        line = p.stdout.readline(32)
        piece.update(line)
        if first:  # at a seam the previous piece already emitted this line
            joined.update(line)
        while chunk := p.stdout.read(1 << 20):
            piece.update(chunk)
            joined.update(chunk)
        output = p.stderr.read().decode("ascii")
        require(p.wait() == 0, "arithmetic failure: " + output.strip())
    require(line == f"{start[0]},{start[1]}\n".encode("ascii"), "canonical start")
    require(piece.hexdigest() == sha, "canonical SHA-256")
    report = json.loads(output)
    require(report["points"] == count, "emitted count")
    return dict(report, start=start, canonical_sha256=sha)


def name_for(k, piece):
    if k < 40:
        return f"path/r{k}/r{k}_path_compact.npz"
    return f"path/r40/pieces/piece_{piece:03d}_compact.npz"


def specifications(z, k, hashes):
    final, total, sha = CLAIMS[k]
    if k != 40:
        return [([1, 1], final, total, sha)]
    require(z.getinfo(MANIFEST).file_size < 65536, "manifest size")
    data = z.read(MANIFEST)
    require(hashlib.sha256(data).hexdigest() == sha == hashes[MANIFEST], "manifest SHA-256")
    manifest = json.loads(data)
    expected = dict(
        kind="linked_gaussian_prime_path",
        target_sq=40,
        start=[1, 1],
        target=final,
        n_pieces=62,
        n_points_listed=total + 61,
        n_points_distinct=total,
    )
    for key, value in expected.items():
        require(manifest[key] == value, "manifest " + key)
    rows = []
    for i, item in enumerate(manifest["pieces"]):
        name = name_for(k, i)
        require(
            item["index"] == i and "path/r40/" + item["certificate"] == name, "manifest piece order"
        )
        require(item["sha256_file"] == hashes[name], "manifest piece hash")
        rows.append((item["start"], item["end"], item["n_points"], item["sha256_canonical_text"]))
    return rows


def check_links(rows, final, total):
    prev, count = [1, 1], 1
    for start, target, size, _ in rows:
        require(start == prev, "piece link")
        prev = target
        count += size - 1
    require(prev == final and count == total, "manifest endpoint or joined length")


def verify(z, k, hashes, binary):
    final, total, _ = CLAIMS[k]
    rows = specifications(z, k, hashes)
    require(len(rows) == (62 if k == 40 else 1), "piece count")
    check_links(rows, final, total)
    joined = hashlib.sha256()
    pieces = []
    for i, (start, target, size, sha) in enumerate(rows):
        name = name_for(k, i)
        print(name, size, "points", file=sys.stderr, flush=True)
        require(0 < z.getinfo(name).file_size <= 160000000, "piece size")
        with tempfile.TemporaryFile() as src:
            with tempfile.TemporaryFile() as buf:
                with z.open(name) as compressed:
                    require(digest(compressed, buf) == hashes[name], "piece digest")
                with zipfile.ZipFile(buf) as npz:
                    prepare(npz, k, start, target, size, sha, src)
            row = arithmetic(binary, src, start, size, sha, joined, i == 0)
        pieces.append(dict(row, target=target, index=i))
    points = 1 + sum(row["points"] - 1 for row in pieces)
    require(pieces[-1]["target"] == final and points == total, "joined target or point count")
    return dict(
        k=k,
        target=final,
        target_norm=norm(final),
        points=points,
        max_step_sq=max(p["max_step_sq"] for p in pieces),
        inward=sum(p["inward"] for p in pieces),
        outward=sum(p["outward"] for p in pieces),
        joined_sha256=joined.hexdigest(),
        pieces=pieces,
    )


def run(root, binary, keys):
    subprocess.run([binary, "--self-test"], check=True)
    hashes = {}
    for line in pinned(root, INDEX).read_text("ascii").splitlines():
        sha, name = line.split("  ")
        require(name not in hashes and re.fullmatch("[a-f0-9]{64}", sha), "index")
        hashes[name] = sha
    results = []
    for archive, group in [(SMALL, list(CLAIMS)[:-1]), (LARGE, [40])]:
        if not set(group).intersection(keys):
            continue
        members = (
            [name_for(40, i) for i in range(62)] + [MANIFEST]
            if archive == LARGE
            else [name_for(k, 0) for k in group]
        )
        with zipfile.ZipFile(pinned(root, archive)) as z:
            member_names(z, members)
            for k in group:
                if k in keys:
                    results.append(verify(z, k, hashes, binary))
                    print(f"K={k} verified", file=sys.stderr, flush=True)
    return {"doi": DOI, "paths": results}


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("directory", type=Path, help="directory containing the ZIPs and file index")
    ap.add_argument("binary", type=Path, help="compiled path.cpp")
    ap.add_argument("--k", nargs="+", type=int, choices=CLAIMS, default=list(CLAIMS))
    ap.add_argument("--match", action="store_true", help="also compare to receipts.json")
    args = ap.parse_args()
    result = run(args.directory, args.binary.resolve(strict=True), args.k)
    if args.match:
        expected = json.loads(Path(__file__).with_name("receipts.json").read_text("ascii"))
        expected["paths"] = [row for row in expected["paths"] if row["k"] in args.k]
        require(result == expected, "receipt mismatch")
    print(json.dumps(result, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
