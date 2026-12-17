#!/usr/bin/env python3
# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Verify the upper certificates of Zenodo 24600452 from the two original ZIPs."""

import argparse
import hashlib
import json
import math
import struct
import subprocess
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent
SMALL = "moat_curve_r20-r36.zip"
LARGE = "moat_curve_r40.zip"
ARCHIVES = {
    SMALL: (
        64249197,
        "a075c7e9f8332fab9462b712ea90c90dcf14e3b7709aa24739822f978e92cd98",
    ),
    LARGE: (
        1546652427,
        "af43ea4c99ed50738818e3a520f7b21eb3f83a393fd705aa2fe80f53bff4884e",
    ),
}
CLAIMS = json.loads((ROOT / "claims.json").read_bytes())


def require(test, why):
    if not test:
        raise ValueError(why)


def authenticate(path):
    size, sha = ARCHIVES[path.name]
    require(path.stat().st_size == size, f"archive length {path}")
    h = hashlib.sha256()
    with path.open("rb") as stream:
        while buf := stream.read(1 << 20):
            h.update(buf)
    require(h.hexdigest() == sha, f"archive hash {path}")


def data_offset(stream, info):
    # The input is the recorded ZIP, with stored members.
    # Never extract archive paths, never execute or import archive contents.
    name = info.filename.encode("ascii")
    stream.seek(info.header_offset)
    header = stream.read(30)
    require(header[:4] == b"PK\x03\x04", "ZIP header")
    n, extra = struct.unpack_from("<HH", header, 26)
    require(
        info.compress_type == zipfile.ZIP_STORED
        and info.compress_size == info.file_size
        and stream.read(n) == name,
        "expected stored member",
    )
    return stream.tell() + extra


def part_plan(part, segments, number):
    wanted = f"files/f{number:06d}.u8z"
    require(
        part["path"] == wanted
        and part["a"] == 0
        and part["b"] == part["moves"]
        and part["reverse"] is False
        and part["pre"] == [],
        "expected full forward part",
    )
    offset = 0
    for s in segments:
        require(s["part"] == number and s["offset"] == offset, "segment coverage")
        require(s["moves"] > 0, "empty segment")
        offset += s["moves"]
    require(offset == part["moves"], "part length")


def plan(path, k):
    """Read a pinned index and pass explicit offsets and boxes to the sweep."""
    claim = CLAIMS[str(k)]
    prefix = f"moat_curve/r{k}/"
    with zipfile.ZipFile(path) as z, path.open("rb") as stream:
        require(len(z.namelist()) == len(set(z.namelist())), "duplicate member")
        index = z.getinfo(prefix + "chain_parts.json")
        require(index.file_size < 1 << 20, "oversize index")
        meta = z.read(index)
        require(hashlib.sha256(meta).hexdigest() == claim["index_sha256"], "index hash")
        m = json.loads(meta)
        require(
            m["kind"] == "moat_curve_chain_parts"
            and m["format"] == 1
            and m["K"] == k
            and m["P"] == claim["P"]
            and m["moves"] == claim["moves"]
            and "n_lo" not in m
            and "n_hi" not in m,
            "index header",
        )
        parts, segs = m["parts"], m["segments"]
        lines = [[k, *m["P"], *m["start"], *m["end"], m["moves"], len(parts)]]
        j = 0
        for i, p in enumerate(parts):
            first = j
            while j < len(segs) and segs[j]["part"] == i:
                j += 1
            batch = segs[first:j]
            part_plan(p, batch, i)
            info = z.getinfo(prefix + p["path"])
            # The native sweep checks the hash of every part before decoding.
            lines.append(
                [
                    data_offset(stream, info),
                    info.file_size,
                    p["moves"],
                    len(batch),
                    p["sha256"],
                ]
            )
            for s in batch:
                lines.append([s["moves"], *s["start"], *s["rows"], *s["cols"]])
        require(j == len(segs), "extra segments")
    return "".join(" ".join(map(str, line)) + "\n" for line in lines).encode("ascii")


def compare(row, claim):
    for key, value in claim.items():
        if key != "index_sha256":
            require(row[key] == value, f"K={claim['K']} {key}: {row[key]} vs {value}")


def audit_receipt():
    """Check the supplied counts against published fields, without replay."""
    rows = json.loads((ROOT / "receipt.json").read_bytes())
    require([x["K"] for x in rows] == [20, 26, 32, 34, 36, 40], "receipt coverage")
    for x in rows:
        compare(x, CLAIMS[str(x["K"])])
        require(x["norm"] == sum(i * i for i in x["P"]), "cap norm")
        require(x["rows"] == math.isqrt((x["n_hi"] - 1) // 2) + 1, "row range")
        require(0 < x["sides"] <= x["moves"], "side count")
        require(0 <= x["retained_cells"] <= x["dangerous_cells"], "inside count")
        require(0 <= x["retained_pairs"] <= x["target_pairs"], "pair count")
    print("Six upper receipts agree with the published fields. No curve replayed.")


def main():
    if sys.argv[1:] == ["--receipt-only"]:
        audit_receipt()
        return
    p = argparse.ArgumentParser(
        description=__doc__,
        epilog="Or run --receipt-only alone to compare recorded counts without replay.",
    )
    p.add_argument(
        "directory", type=Path, help="directory containing the unmodified archives"
    )
    p.add_argument("executable", type=Path, help="local build of curve.cpp")
    p.add_argument(
        "--k",
        type=int,
        choices=list(map(int, CLAIMS)),
        action="append",
        help="repeatable, default all six",
    )
    p.add_argument("--jobs", type=int, choices=(1, 2), default=1)
    a = p.parse_args()
    done = set()
    for k in a.k or map(int, CLAIMS):
        path = a.directory / (LARGE if k == 40 else SMALL)
        if path not in done:
            authenticate(path)
            done.add(path)
        raw = subprocess.run(
            [a.executable.resolve(), path, str(a.jobs)],
            check=True,
            input=plan(path, k),
            stdout=subprocess.PIPE,
        ).stdout
        result = json.loads(raw)
        compare(result, CLAIMS[str(k)])
        print(json.dumps(result, sort_keys=True), flush=True)


if __name__ == "__main__":
    try:
        main()
    except (
        OSError,
        ValueError,
        KeyError,
        zipfile.BadZipFile,
        subprocess.CalledProcessError,
    ) as error:
        sys.exit(f"Upper certificate check failed. {error}")
