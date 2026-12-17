# /// script
# requires-python = ">=3.10"
# dependencies = ["numpy>=1.23"]
# ///
"""Sample J. Tinsman's K=40 path for the two views in §6.17.

This is a plotter. Use compare.py for the full verification.
"""
import argparse
import csv
import json
from pathlib import Path
import sys
import tempfile
import zipfile

import numpy as np

import compare


def sample(directory, out):
    reports = json.loads(Path(__file__).with_name("receipts.json").read_text("ascii"))
    path = reports["paths"][-1]
    check = compare.require
    check(path["k"] == 40 and len(path["pieces"]) == 62, "wrong path")
    hashes = {name: digest for digest, name in (
        row.split("  ") for row in compare.pinned(directory, compare.INDEX).read_text("ascii").splitlines()
    )}
    writer = csv.writer(out, lineterminator="\n")
    writer.writerow(("piece", "jump", "a", "b"))
    j = 0
    p = [1, 1]
    with zipfile.ZipFile(compare.pinned(directory, compare.LARGE)) as z:
        for i, part in enumerate(path["pieces"]):
            check(part["index"] == i and part["start"] == p, "piece link")
            name = compare.name_for(40, i)
            with tempfile.TemporaryFile() as raw, tempfile.TemporaryFile() as packed:
                with z.open(name) as src:
                    check(compare.digest(src, packed) == hashes[name], "piece digest")
                with zipfile.ZipFile(packed) as f:
                    compare.prepare(f, 40, p, part["target"], part["points"],
                                    part["canonical_sha256"], raw)
                head = list(map(int, raw.readline().split()))
                steps = np.asarray(head[8:], dtype=np.int64).reshape((-1, 2))
                check(np.all(np.sum(steps * steps, axis=1) <= 40), "step table")
                n = part["points"] - 1
                writer.writerow((i, j, *p))
                low = high = compare.norm(p)
                while n:
                    size = min(500000, n)
                    ids = np.frombuffer(raw.read(size), dtype=np.uint8)
                    check(len(ids) == size, "truncated")
                    q = np.cumsum(steps[ids], axis=0) + p
                    norms = q[:, 0] ** 2 + q[:, 1] ** 2
                    low, high = min(low, int(norms.min())), max(high, int(norms.max()))
                    p = q[-1].tolist()
                    n -= size
                    j += size
                    writer.writerow((i, j, *p))
                check(not raw.read(1), "trailing bytes")
                check(p == part["target"], "end")
                check((low, high) == (part["min_norm"], part["max_norm"]), "extrema")
    check(p == path["target"] and j == path["points"] - 1, "path")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("data", type=Path)
    sample(parser.parse_args().data, sys.stdout)
