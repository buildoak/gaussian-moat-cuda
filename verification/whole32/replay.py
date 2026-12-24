# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Compare the disk with the GPU runs. Optionally repeat the merge from 64 cuts."""

import argparse
import csv
import gzip
from hashlib import sha256
import json
from math import isfinite, isqrt
import os
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
EVIDENCE = HERE/"evidence"
GPU = HERE.parents[1]/"paper"/"evidence"/"source32"/"measurements"/"runs.csv"
RADIUS = 2823061
PARTS = 64


def require(condition, label):
    if not condition:
        raise ValueError(label)


def unique(items):
    table = dict(items)
    require(len(items) == len(table), "duplicate key")
    return table


def digest(data):
    return sha256(data).hexdigest()


def inventory(root, name="SHA256SUMS"):
    lines = (root/name).read_text(encoding="ascii").splitlines()
    return unique([(file, sha) for sha, file in (line.split("  ") for line in lines)])


def source():
    paths = [HERE/name for name in ("whole32.cpp", "graph.hpp", "receipt.hpp", "primes.hpp",
                                  "../direct-annulus/sha256.hpp")]
    return digest(b"".join(p.read_bytes() for p in paths))


def check_result(data):
    info = json.loads(data, object_pairs_hook=unique)
    expected = {
        "schema": "WHOLE32_DISK_V1", "status": "DIAGNOSTIC_NON_CLAIM",
        "scope": "FULL", "source_sha256": source(), "k_sq": 32, "radius": RADIUS,
        "x_begin": 0, "x_end": isqrt(RADIUS**2//2)+1, "origin_neighbors": 6,
        "diagonal": 1, "outer_begin_norm_sq": RADIUS**2+32-isqrt(128*RADIUS**2),
        "meets_outer": False,
    }
    fields = {"lattice_sites", "primes", "axis", "edges", "unions", "components",
              "sum_x", "sum_y", "moment_mod_2_64", "sum_norm_sq", "neighbor_bits",
              "source_primes", "source_sum_norm_sq", "farthest", "max_norm_sq",
              "collar_primes", "last_outer_touched"}
    require(set(info) == expected.keys() | fields, "disk summary fields")
    for key, value in expected.items():
        require(type(info[key]) is type(value) and info[key] == value, key)
    for k in fields-{"farthest"}:
        require(type(info[k]) is int and info[k] >= 0, k)
    a, b = info["farthest"]
    require(type(a) is int and type(b) is int and 0 < a < b, "octant")
    n = a*a+b*b
    require(n == info["max_norm_sq"] < info["outer_begin_norm_sq"], "separation")
    require(n > 2 and n%2 and all(n%i for i in range(3, isqrt(n)+1, 2)), "tip primality")
    require(info["last_outer_touched"] == isqrt(n+32+isqrt(128*n)), "last radius")
    p, seen = info["primes"], info["source_primes"]
    first = ((0, 3), (1, 1), (1, 2), (1, 4), (2, 3), (2, 5))
    require(info["neighbor_bits"] == sum(1 << (6*x+y) for x,y in first), "starting points")
    require(info["components"] == p-info["unions"] and
            seen-1 <= info["unions"] <= info["edges"], "forest identities")
    require(6 <= seen <= p-info["collar_primes"] <= p <= info["lattice_sites"], "counts")
    total, part = info["sum_norm_sq"], info["source_sum_norm_sq"]
    require(n <= part <= seen*n and 2*(p-seen) <= total-part <= (p-seen)*RADIUS**2,
            "norm sums")
    # All but 1+i contribute 1 modulo four. Axis points contribute odd squares.
    require((part-seen) % 4 == (total-p) % 4 == 1, "sums modulo four")
    require(info["sum_x"] <= info["sum_y"] <= RADIUS*p and
            (info["sum_x"]+info["sum_y"])%2 == (p-1)%2 and
            info["moment_mod_2_64"] < 2**64, "coordinate sums")
    require(digest(GPU.read_bytes()) == inventory(GPU.parent)[GPU.name], "GPU runs.csv")
    with GPU.open(encoding="ascii", newline="") as f:
        gpu = [row for row in csv.DictReader(f) if int(row["outer"]) == RADIUS]
    require([row["case"] for row in gpu] == ["warmup", "run1", "run2", "run3"],
            "four named GPU rows")
    for row in gpu:
        require(tuple(int(row[k]) for k in ("in_disk", "reachable", "a", "b", "norm_sq"))
                == (p, seen, a, b, n) and row["outer_contact"] == "False", row["case"])
    return info


def check_journals(root, summary):
    with (root/"plan.csv").open(encoding="ascii", newline="") as f:
        rows = [{k: int(v) for k, v in row.items()} for row in csv.DictReader(f)]
    require(len(rows) == PARTS, "plan length")
    end = 0
    for i, row in enumerate(rows):
        require(i == row["part"] and end == row["x_begin"] < row["x_end"] <= summary["x_end"],
                "adjacent strips")
        census = sum(isqrt(RADIUS**2-x*x)-x+1 for x in range(end, row["x_end"]))
        require(census == row["sites"], f"site count for strip {i}")
        end = row["x_end"]
    require(end == summary["x_end"], "covered x range")
    saved = {}
    elapsed = []
    prefix_edges = {}
    for merge in (False, True):
        name = "replay" if merge else "scan"
        with gzip.open(root/(name+".txt.gz"), "rt", encoding="ascii") as f:
            events = [unique([item.split("=") for item in line.split()]) for line in f]
        first, last = events[0], events[-1]
        require(first["event"] == "configuration" and last["event"] == "complete",
                f"{name} incomplete")
        require(first["source_sha256"] == source() and
                [int(first[k]) for k in ("radius", "parts", "begin", "end", "resume", "merge_only")]
                == [RADIUS, PARTS, 0, PARTS, 0, int(merge)], "configuration")
        jobs = int(first["jobs"])
        running = {}
        completed = set()
        times = [float(ev["elapsed_s"]) for ev in events]
        require(times == sorted(times) and all(isfinite(t) and t >= 0 for t in times), "event times")
        elapsed.append(times[-1])
        sites = primes = edges = 0
        joined = 0
        for ev in events[1:-1]:
            i = int(ev["part"])
            require(0 <= i < PARTS, "strip index")
            plan = rows[i]
            action = ev["event"]
            if action == "merged":
                require(i == joined and (merge or len(completed) == PARTS), "merge order")
                strip = saved[i]
                sites += int(strip["sites"])
                primes += int(strip["primes"])
                require([int(ev[k]) for k in ("next_x", "sites", "primes")]
                        == [plan["x_end"], sites, primes], "prefix counts")
                require(int(ev["edges"]) >= edges+int(strip["edges"]), "seam edge count")
                edges = int(ev["edges"])
                require(prefix_edges.setdefault(i, edges) == edges, "different edge totals at cut")
                joined += 1
                continue
            require(not merge and joined == 0, "unexpected scan operation")
            if action == "start":
                require(i not in running and i not in completed and len(running) < jobs, "start")
                require([int(ev[k]) for k in ("begin", "end", "planned_sites")] ==
                        [plan["x_begin"], plan["x_end"], plan["sites"]], "strip plan")
                running[i] = plan["x_begin"]
            elif action == "progress":
                x = int(ev["next_x"])
                require(running[i] < x <= plan["x_end"] and
                        int(ev["primes"]) <= int(ev["sites"]) <= plan["sites"], "strip progress")
                running[i] = x
            elif action == "saved":
                require(i in running and plan["sites"] == int(ev["sites"]), "strip size")
                running.pop(i)
                require(0 <= int(ev["boundary_groups"]) <= int(ev["groups"])
                        <= int(ev["primes"]) <= plan["sites"], "strip groups")
                require(len(bytes.fromhex(ev["payload_sha256"])) == 32, "payload checksum")
                completed.add(i)
                saved[i] = ev
            else:
                raise ValueError("unexpected event "+action)
        require(joined == PARTS and not running, "missing final strip")
        for k, v in (("lattice_sites", sites), ("primes", primes), ("edges", edges)):
            require(summary[k] == v, f"{name} {k}")
    print(f"PASS {PARTS} strips, {sites:,} sites. Original scan and merge {elapsed[0]:.3f} s."
          f" Second merge {elapsed[1]:.3f} s.")
    return saved


def verify_cuts(path, saved, table):
    for i in range(PARTS):
        name = f"strip-{i}.cut"
        raw = (path/name).read_bytes()
        require(len(raw) == int(saved[i]["receipt_bytes"]) and digest(raw) == table[name],
                f"archived cut {i}")
        require(digest(raw[:-32]) == raw[-32:].hex() == saved[i]["payload_sha256"],
                f"strip {i} payload")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cuts", type=Path, help="original 64 checkpoints for native replay")
    parser.add_argument("--result", type=Path, help="also compare a fresh run, with any strip count")
    parser.add_argument("--arithmetic", action="store_true", help="repeat independent prime sums")
    opt = parser.parse_args()
    root = EVIDENCE
    hashes = inventory(root)
    require(set(hashes) == {p.name for p in root.iterdir()}-{"SHA256SUMS"}, "evidence inventory")
    for name, h in hashes.items():
        require(digest((root/name).read_bytes()) == h, name)
    original = (root/"disk.json").read_bytes()
    info = check_result(original)
    saved = check_journals(root, info)
    table = inventory(root, "strips.sha256")
    require(set(table) == {f"strip-{i}.cut" for i in range(PARTS)}, "cut inventory")
    lines = (root/"norms.tsv").read_text(encoding="ascii").splitlines()
    radius, diagonal, axis, other, total = map(int, lines[-1].split())
    require((radius, diagonal, diagonal+axis+other, total)
            == (RADIUS, 2, info["sum_norm_sq"], info["sum_norm_sq"]), "prime sum")
    print(f"PASS {info['primes']:,} primes, {info['source_primes']:,} in the origin component."
          f" Farthest {tuple(info['farthest'])}. All four GPU rows agree.")
    if opt.result:
        require(original == opt.result.read_bytes(), "different scientific summary")
        print("PASS byte-identical disk summary")
    if opt.cuts or opt.arithmetic:
        with TemporaryDirectory() as tmp:
            build = Path(tmp)
            subprocess.run(["sh", "build.sh"], cwd=HERE, env=dict(os.environ, BUILD=tmp), check=True)
            if opt.arithmetic:
                radii = [line.split()[0] for line in lines]
                computed = subprocess.check_output([build/"norm_sum", *radii])
                require(computed == (root/"norms.tsv").read_bytes(), "independent prime sums")
                print("PASS sum of norms by rational primes")
            if opt.cuts:
                verify_cuts(opt.cuts, saved, table)
                result = subprocess.check_output([build/"whole32", "--radius", str(RADIUS),
                    "--parts", str(PARTS), "--merge", "--dir", opt.cuts], stderr=subprocess.PIPE)
                require(result == original, "different checkpoint replay")
                print("PASS native re-merge of the 64 original checkpoints")
    print("These checks rely on the computations inside the strips.")


if __name__ == "__main__":
    main()
