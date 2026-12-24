# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Rebuild the seven K=36 paper tiles without importing campaign code.

Run with a JSON file written by cuda_tile_capture, or with --reference-only to
compute pure CPU expectations. An observed match checks the supplied values,
not their provenance. Keep the original file, build and device records.
"""

import argparse
import hashlib
import json
import math
from pathlib import Path
import re
import sys

# Independently fix the inputs. Never let the file choose the region to check.
CASES = {
    "T": (73000000, 73008192, 19999744, 70206976),
    "right": (73000000, 73008192, 20000000, 70206976),
    "left": (73000000, 73008192, 19999488, 70206976),
    "bottom": (73000000, 73008192, 19999744, 70206720),
    "top": (73000000, 73008192, 19999744, 70207232),
    "axis": (4823055, 4831247, 0, 4823040),
    "tip": (80000000, 80015790, 56579584, 56579584),
}
SIDE, JUMP = 256, 6
HALO = SIDE + 1 + 2 * JUMP
FACES = ("bottom", "top", "left", "right")


def require(ok, message):
    if not ok:
        raise ValueError(message)


def prime(n):
    """Deterministic 64-bit Miller–Rabin using the independent verifier's bases."""
    if n < 2:
        return False
    for p in (2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37):
        if n % p == 0:
            return n == p
    d = n - 1
    while d % 2 == 0:
        d //= 2
    for a in (2, 325, 9375, 28178, 450775, 9780504, 1795265022):
        if a % n == 0:
            continue
        v = pow(a, d, n)
        if v == 1:
            continue
        power = d
        while v != n - 1:
            power *= 2
            if power == n - 1:
                return False
            v = v * v % n
    return True


# The first kernel counts sieve survivors before clipping. Check the count
# independently by divisibility of norms, with the special x=0 sieve rule.
SMALL = [p for p in range(2, 10001) if prime(p)]
DIVISORS = math.prod(SMALL)
AXIS_DIVISORS = 2 * math.prod(p for p in SMALL if p % 4 == 1)


def components(points):
    """Return minimum-index roots, member lists and edge count by graph traversal."""
    # Scan pairs in (y, x) order. Once y differs by more than six, no
    # later point can form a permitted edge with the current point.
    graph = [[] for _ in points]
    edges = 0
    for i, (x, y) in enumerate(points):
        for j in range(i + 1, len(points)):
            a, b = points[j]
            if b - y > JUMP:
                break
            if (x - a) ** 2 + (y - b) ** 2 <= JUMP**2:
                graph[i].append(j)
                graph[j].append(i)
                edges += 1
    roots = [-1] * len(points)
    groups = []
    for i in range(len(points)):
        if roots[i] >= 0:
            continue
        roots[i] = i
        group = [i]
        for v in group:
            for w in graph[v]:
                if roots[w] < 0:
                    roots[w] = i
                    group.append(w)
        groups.append(group)
    return roots, groups, edges


def reference(name):
    ri, ro, x0, y0 = CASES[name]
    points, positions, marks = [], [], []
    bitmap = [0] * (9 * HALO)
    candidates = 0
    active = False
    for row in range(HALO):
        y = y0 + row - JUMP
        for col in range(HALO):
            x = x0 + col - JUMP
            n = x*x + y*y
            candidates += math.gcd(n, DIVISORS if x else AXIS_DIVISORS) == 1
            if not (0 <= x <= y and ri**2 <= n <= ro**2):
                continue
            if x0 <= x <= x0 + SIDE and y0 <= y <= y0 + SIDE:
                active = True
            if not (prime(n) if x else y % 4 == 3 and prime(y)):
                continue
            points.append((x, y))
            positions.append(row * HALO + col)
            bitmap[row * 9 + col // 32] |= 1 << (col % 32)
            marks.append(int(n <= (ri + JUMP)**2) + 2 * int(n >= (ro - JUMP)**2))
    require(active and points and x0 % SIDE == y0 % SIDE == 0, f"bad fixture {name}")
    roots, groups, edges = components(points)

    def face_coords(i, f):
        a, b = points[i][0] - x0, points[i][1] - y0
        return ((a, b), (a, b - SIDE), (b, a), (b, a - SIDE))[f]

    strips = [[i for i in range(len(points)) if abs(face_coords(i, f)[1]) <= JUMP]
              for f in range(4)]
    visible = {roots[i] for strip in strips for i in strip}
    visible.update(roots[i] for i, bits in enumerate(marks) if bits)
    labels = [0] * len(points)
    flags = []
    report = bytearray(256)
    require(candidates <= 16384 and len(points) <= 8192 and len(visible) <= 128,
            f"unexpected capacity failure on {name}")
    for root in sorted(visible):
        flags.append(0)
        labels[root] = len(flags)
    for root, bits in zip(roots, marks):
        if bits:
            flags[labels[root] - 1] |= bits
    for i, bits in enumerate(flags):
        for mask, start in ((1, 196), (2, 212)):
            if bits & mask:
                report[start + i // 8] |= 1 << (i % 8)

    faces, ports = [], []
    offset = 4
    for f, indices in enumerate(strips):
        local_roots, local_groups, _ = components([points[i] for i in indices])
        reps, ordered = [], []
        for group in local_groups:
            members = [indices[k] for k in group]
            rep = min(members, key=lambda i: face_coords(i, f))
            label = labels[roots[rep]]
            require(label and all(roots[i] == roots[rep] for i in members),
                    f"strip escaped its halo component on {name}")
            rec = [*face_coords(rep, f), rep, label]
            reps.append(rec)  # debug download precedes the on-chip sort
            ordered.append((rec, sorted(points[i] for i in members)))
        faces.append({"indices": indices, "roots": local_roots, "representatives": reps})
        ordered.sort()
        ports.append([members for _, members in ordered])
        require(offset + len(ordered) <= 196, f"too many ports on {name}")
        report[f] = len(ordered)
        for rep, _ in ordered:
            report[offset] = rep[3]
            offset += 1

    constants = f"K=36;R_inner={ri};R_outer={ro};offset=0,0;collar=6"
    expected = {
        "name": name, "radii": [ri, ro], "origin": [x0, y0],
        "index": [x0 // SIDE, y0 // SIDE],
        "constants_sha256": hashlib.sha256(constants.encode()).hexdigest(),
        "candidates": candidates, "bitmap": bitmap, "prime_pos": positions,
        "halo_roots": roots, "marks": marks, "labels_by_root": labels,
        "group_marks": flags, "faces": faces, "debug_report": list(report),
        "dispatch_report": list(report), "cpu_report": list(report),
    }
    summary = {
        "name": name, "origin": [x0, y0], "radii": [ri, ro],
        "candidates": candidates, "primes": len(points), "edges": edges,
        "halo_groups": len(groups), "retained_groups": len(flags),
        "inner_primes": marks.count(1), "outer_primes": marks.count(2),
        "inner_groups": flags.count(1), "outer_groups": flags.count(2),
        "ports": list(report[:4]), "report_sha256": hashlib.sha256(report).hexdigest(),
    }
    return expected, summary, ports


def compare(actual, expected, path):
    # JSON booleans and floating-point values must never pass as integers.
    require(type(actual) is type(expected), f"{path} has the wrong type")
    if isinstance(expected, dict):
        require(actual.keys() == expected.keys(), f"{path} has different fields")
        for key, value in expected.items():
            compare(actual[key], value, f"{path}.{key}")
    elif isinstance(expected, list):
        require(len(actual) == len(expected), f"{path} has the wrong length")
        for i, value in enumerate(expected):
            compare(actual[i], value, f"{path}[{i}]")
    else:
        require(actual == expected, f"{path} expected {expected}, observed {actual}")


def unique_keys(pairs):
    out = dict(pairs)
    require(len(out) == len(pairs), "duplicate key in capture")
    return out


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    inputs = parser.add_mutually_exclusive_group(required=True)
    inputs.add_argument("capture", nargs="?", type=Path)
    inputs.add_argument("--reference-only", action="store_true")
    parser.add_argument("--commit", help="require this exact source revision")
    args = parser.parse_args()
    result = {"status": "CPU_REFERENCE_ONLY", "tiles": []}
    if args.capture:
        raw = args.capture.read_bytes()
        doc = json.loads(raw, object_pairs_hook=unique_keys)
        require(doc["schema"] == "tileop-k36-capture-v1", "wrong capture schema")
        require(re.fullmatch(r"[0-9a-f]{12}|[0-9a-f]{40}", doc["commit"]), "missing source ID")
        require(not args.commit or doc["commit"] == args.commit, "wrong source ID")
        require(re.fullmatch(r"[0-9]{2,3}", doc["cuda_arch"]), "expected a single CUDA arch")
        require(doc["cpu_fj64_sha256"] ==
                "92b8b0ea7ae8703a3fae4f7a1581dd0d04e041bde4eb1d23621a8f39846e909c",
                "wrong FJ64 table")
        compare(doc["capacities"], [16384, 8192, 128, 192], "capacities")
        require(len(doc["tiles"]) == len(CASES), "wrong number of tiles")
        device = doc["tiles"][0]["device"]
        require(isinstance(device, str) and device.strip(), "missing device name")
        result.update(status="DIAGNOSTIC_TILE_COMPARISON_PASS", device=device,
                      commit=doc["commit"], cuda_arch=doc["cuda_arch"],
                      capture_sha256=hashlib.sha256(raw).hexdigest())
    elif args.commit:
        parser.error("--commit requires a capture")

    interfaces = {}
    for i, name in enumerate(CASES):
        expected, summary, interfaces[name] = reference(name)
        if args.capture:
            expected["device"] = device
            compare(doc["tiles"][i], expected, name)
        result["tiles"].append(summary)
    for f, neighbor in enumerate(FACES):
        require(interfaces["T"][f] == interfaces[neighbor][f ^ 1],
                f"shared port membership or order mismatch on {neighbor}")
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    try:
        main()
    except (OSError, TypeError, KeyError, IndexError, ValueError) as error:
        sys.exit(f"Rejected tile capture: {error}")
