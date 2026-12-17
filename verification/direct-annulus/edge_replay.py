# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Reconstruct the last join of all three K=40 sweeps."""

import argparse
import gzip
import json
from math import isqrt
from pathlib import Path
import subprocess
import tempfile

from join40 import join, packet
from one_edge import A, CASE, LIMITS, N, P, PART, T, TIPS, U, V, build_variant, modified
from receipts import collect, single_run, verify_execution
from records import (EVIDENCE, HERE, MAXIMUM, MOD, SHARED, build, check_machine, check_record,
                     check_timing, compile_one, digest, exact, fingerprint, original_bytes,
                     member, parse, require)
from reproduce import create, encode

SPLIT = LIMITS[0]
PREFIX = (0, SPLIT)
FILE = "one-jump.json"
PORTS = "one-jump-contacts.json.gz"
ADDITIVE = ("lattice_sites", "odd_offaxis_sites", "fermat_tests", "axis_primes",
            "diagonal_primes", "vertices", "inner_sites", "outer_sites", "sum_x", "sum_y")
FOUR = {T, A, (T[0]-4, T[1]-4), (T[0]-1, T[1]-5)}
D = (T[0]+48, T[1]-50)


def norm(p):
    return sum(n*n for n in p)


def width(n):
    # Largest integer outer radius <= sqrt(n) + sqrt(40), less the inner radius.
    return isqrt(n + 40 + isqrt(160*n)) - CASE.inner


def distance(p, q):
    return sum((a-b)**2 for a, b in zip(p, q, strict=True))


def local_check():
    """No extra candidate in the overgraph can slip into the four through the back."""
    sites = {(x+dx, y+dy) for (x, y) in FOUR
             for dx in range(-6, 7) for dy in range(-6, 7) if dx*dx+dy*dy <= 40}
    exact(len(sites), 274, "four-disk population")
    require(all(SPLIT <= x < CASE.stop and x < y and
                (CASE.inner+7)**2 < norm((x, y)) <= CASE.outer**2 for x, y in sites),
            "four-disk neighbourhood inside the last slice and away from the inner collar")
    require({p for p in sites if pow(2, norm(p)-1, norm(p)) == 1} == FOUR | {P},
            "unexpected Fermat survivor")
    require({p for p in sites if member(CASE, *p)} == FOUR | {P}, "unexpected exit")
    require({p for p in FOUR if distance(p, P) <= 40} == {A}, "P–A is the only entrance")
    require(all(distance(p, A) <= 40 or distance(p, T) <= 40 for p in FOUR)
            and any(max(distance(p, A), distance(p, T)) <= 40 for p in FOUR),
            "connected four")
    require(norm(T) > norm(U) > norm(V) > norm(D) >
            max(norm(p) for p in (FOUR-{T}) | {P}),
            "expected ordering of alternative finishes")
    # A route to T in slice 63 reaches P first. These short continuations
    # show that U,V,D also belong to the same component inside this slice.
    folder = HERE.parent/"direct-walk"
    walk = parse((folder/"k40.json").read_bytes())["path"]
    portion = [(p["a"], p["b"]) for p in walk[-21:]]
    exact(portion[-4:], [P, A, (T[0]-4, T[1]-4), T], "entrance of saved route")
    side = parse((folder/"last-metre.json").read_bytes())
    exact(side["offsets_from"], T, "origin of offsets")

    def positions(key):
        return [(T[0]+x, T[1]+y) for x, y in side[key]]

    stem = positions("F_to_G")
    path = portion[:-3][::-1]
    exact(path[-1], stem[0], "fork F")
    for name, target in (("U", U), ("V", V), ("D", D)):
        end = positions("G_to_U" if name == "U" else "G_to_V")
        if name == "D":
            end = end[:-1]+[(T[0]+46, T[1]-58), (T[0]+48, T[1]-52), D]
        exact(end[0], stem[-1], "fork G")
        exact(end[-1], target, "alternative finish")
        route = path + stem[1:] + end[1:]
        require(FOUR.isdisjoint(route) and all(
            SPLIT <= x < CASE.stop and 0 < x < y and
            CASE.inner**2 <= norm((x, y)) <= CASE.outer**2 and member(CASE, x, y)
            for x, y in route), "alternative route from P stays in the last slice")
        require(all(0 < distance(a, b) <= 40 for a, b in zip(route, route[1:])),
                "alternative route from P has an invalid jump")


def difference(old, new):
    """Changing exactly one undirected edge should preserve the entire site census."""
    for key in (*ADDITIVE, "mixed_moment_mod2_64", "x_begin", "x_end"):
        exact(old[key], new[key], f"unchanged {key}")
    exact(old["edges"]-new["edges"], 1, "one less edge")
    exact(new["components"]-old["components"], 1, "the four split off")
    require(tuple(new["farthest"]) not in FOUR, "a deleted destination is still reachable")
    require(new[MAXIMUM] <= old[MAXIMUM], "deletion increased reach")


def ignore_ends(old, new):
    """The maximum may change. All vertices and edges must remain."""
    for key in (*ADDITIVE, "mixed_moment_mod2_64", "edges", "components"):
        exact(new[key], old[key], f"unchanged graph, {key}")
    require(new[MAXIMUM] <= old[MAXIMUM], "ignoring sites increased the maximum")
    require(tuple(new["farthest"]) not in TIPS, "an ignored point was reported")


def sealed_contact(original, other):
    """The marked component of T does not meet the only internal cut of slice 63.

    If it did, T or another maximum of the same norm with a better tie break
    would be reported on that cut. T is the winner in the full slice record.
    """
    require(all(tuple(g[:2]) not in TIPS for g in original["groups"]),
            "a tip was carried to the joining cut")
    def without_record(packet):
        return {key: value for key, value in packet.items() if key != "record_sha256"}
    exact(without_record(original), without_record(other), "identical contact fields")


def compare_maxima(on, off, rest):
    """Only A,B,C,T become inaccessible. U and V remain accessible, with U farther."""
    exact(on["farthest"], T, "ordinary maximum in the last slice")
    require(rest[MAXIMUM] >= norm(D), "the known route to D was missed")
    best = min((U, rest["farthest"]), key=lambda p: (-norm(p), p[0], p[1]))
    exact(off["farthest"], best, "winner after deletion, including ties")
    exact(off[MAXIMUM], norm(best), "deleted and residual maxima")


def check_scope(prefix, results):
    """Separate endpoints in the last piece from endpoints anywhere.

    Any walk entering the last piece meets one of the twelve contact
    columns, so its final component is represented in the seam traversal.
    Even the best marked component there falls short of D. No excursion
    over this cut can improve any of the three local maxima. The prefix
    already has a better result than T and keeps it in every experiment.
    """
    require(prefix[MAXIMUM] > norm(T), "the prefix should beat the last piece")
    for row in results:
        best = row["join"]["max_reached_at_seam"]
        require(best is not None and norm(best) < norm(D),
                "a component reaching the cut might affect the last piece")
        for key in ("farthest", MAXIMUM):
            exact(row["totals"][key], prefix[key], "unrestricted maximum, "+key)


def glue(prefix, last, left, right):
    """Two site populations are disjoint. Their edge lists miss the seam edges."""
    control = join(CASE, prefix, last, left, right)
    result = {key: prefix[key]+last[key] for key in ADDITIVE}
    moment = "mixed_moment_mod2_64"
    result[moment] = (prefix[moment] + last[moment]) % MOD
    result["edges"] = prefix["edges"] + last["edges"] + control["seam_edges"]
    result["components"] = (prefix["components"] + last["components"]
                            - control["seam_unions"])
    for key in ("farthest", MAXIMUM):
        result[key] = control[key]
    exact(norm(result["farthest"]), result[MAXIMUM], "merged maximum")
    require(result[MAXIMUM] >= max(prefix[MAXIMUM], last[MAXIMUM]), "lost a maximum")
    result["width"] = width(result[MAXIMUM])
    return {"totals": result, "join": control}


def check_prefix(prefix, manifest):
    partials = [piece["record"] for piece in manifest["pieces"][:PART]]
    for key in ADDITIVE:
        exact(sum(record[key] for record in partials), prefix[key], f"prefix {key}")
    m = "mixed_moment_mod2_64"
    exact(sum(record[m] for record in partials) % MOD, prefix[m], "prefix moment")
    require(max(row[MAXIMUM] for row in partials) <= prefix[MAXIMUM], "lost prefix maximum")


def variant(data, geo, other):
    """All three computations use different source identities."""
    original = data["other" if other else "without"]
    if other:
        exact(original["schema"], "other-ends-slice-v1", "other destinations version")
        exact(original["ignored_in_maximum"], TIPS, "excluded destinations")
    else:
        exact(original["schema"], "one-edge-slice-v1", "deletion version")
        exact(original["order"], [list(P), list(A)], "forbidden pair")
    fingerprint(original["cut_sha256"])
    alternate, execution = original["record"], original["execution"]
    exact(execution["source_sha256"], modified(other)[1], "changed source")
    exact(execution["record_sha256"], digest(original_bytes(alternate)), "altered output")
    fingerprint(execution["log_sha256"])
    check_machine(execution["host"])
    check_record(alternate, CASE, geo, LIMITS)
    check_timing(execution["resources"], alternate, execution["host"])
    return alternate


def scan_paper(data, cuts, base, manifest, geo):
    """Check all three calculations, keeping their different meanings visible."""
    exact(data["schema"], "last-join-v1", "comparison version")
    exact(data["base_sha256"], digest(base), "ordinary run")
    fingerprint(data["tail_boundary_sha256"])
    local_check()
    verify_execution("k40", CASE, base, manifest, geo)
    require(manifest["mode"] == "chunks" and len(manifest["pieces"]) == N,
            "expected the 64-part K40 sweep")
    ordinary = parse(base)
    prefix = data["prefix"]
    tail = manifest["pieces"][PART]["record"]
    check_prefix(prefix, manifest)
    check_record(prefix, CASE, geo, PREFIX)
    alternate = variant(data, geo, False)
    other = variant(data, geo, True)
    difference(tail, alternate)
    ignore_ends(tail, other)
    compare_maxima(tail, alternate, other)
    exact(alternate["farthest"], U, "last piece after deletion")
    exact(other["farthest"], D, "last piece except T,U,V")
    exact(sorted(cuts), ["left", "original", "other", "without"], "four sets of contacts")
    on = glue(prefix, tail, cuts["left"], cuts["original"])
    off = glue(prefix, alternate, cuts["left"], cuts["without"])
    rest = glue(prefix, other, cuts["left"], cuts["other"])
    for key in ("other", "without"):
        sealed_contact(cuts["original"], cuts[key])
    exact(data["original_join"], on, "first merge")
    exact(data["altered_join"], off, "second merge")
    exact(data["other_join"], rest, "third merge")
    for key, n in on["totals"].items():
        if key != "width":
            exact(n, ordinary[key], "baseline native merge, "+key)
    exact(on["totals"]["width"]+CASE.inner+1,
          ordinary["first_outer_without_candidate_crossing"], "ordinary first clear radius")
    check_scope(prefix, (on, off, rest))
    for key, op, field in (("edges", 1, "seam_edges"), ("components", -1, "seam_unions")):
        cross = op * (prefix[key] - sum(p["record"][key] for p in manifest["pieces"][:PART]))
        require(cross >= 0, f"negative prefix {key} increment")
        exact(cross+on["join"][field], manifest[field], f"combined {field}")
    a, b = on["totals"], off["totals"]
    # Just like a piece, the whole graph loses one edge and no vertices.
    difference(dict(a, x_begin=0, x_end=CASE.stop), dict(b, x_begin=0, x_end=CASE.stop))
    c = rest["totals"]
    ignore_ends(a, c)
    for field in ("seam_edges", "seam_unions", "contact_sites", "contact_groups"):
        exact(on["join"][field], rest["join"][field], "same connectivity "+field)
    print("Contact sites", on["join"]["contact_sites"], "groups", on["join"]["contact_groups"])
    print("Best marked group at the cut", on["join"]["max_reached_at_seam"])
    print(f"Finish at x ≥ {SPLIT:,} after folding")
    for label, part in (("With P–A    ", tail), ("Without P–A ", alternate), ("Except T,U,V", other)):
        print(label, part["farthest"], part[MAXIMUM], "width", width(part[MAXIMUM]))
    print("Any finish, all three runs", a["farthest"], a[MAXIMUM], "width", a["width"])
    print("Upper bounds depend on the sweeps and the component data sent to the seam.")


def read_variant(folder, tmp, other, ordinary):
    name = "other" if other else "without"
    alternate = parse((folder/(name+".run.json")).read_bytes())
    receipt = folder/(name+".seam")
    skipped = receipt.read_bytes()
    # These three runs use the same 64-column slabs in the last slice.
    # Everything between the maximum and the checksum should be identical,
    # including the cut which faces the outer end of the x range.
    require(ordinary[224:-32] == skipped[224:-32], "different boundary bytes in final slice")
    row = (folder/(name+".json")).read_bytes()
    exact(digest(skipped), alternate["cut_sha256"], "changed tail")
    exact(parse(row), alternate["record"], "changed tail output")
    work = tmp/name
    work.mkdir()
    binary, source = build_variant(work, other)
    replayed = subprocess.check_output([
        str(binary), *CASE.args(), "--x-begin", str(SPLIT), "--merge", str(receipt)])
    exact(digest(replayed), digest(row), "native validation of the last piece")
    metadata = single_run(row, (folder/(name+".log")).read_bytes(),
                          alternate["execution"]["host"], source)
    exact(metadata, alternate["execution"], "changed execution")
    return alternate, packet(skipped, CASE, LIMITS, source, "left", alternate["record"])


def pack(out, parts, altered, other_folder, tmp):
    """Produce contact lists. Never replace the source tags of native receipts."""
    out.mkdir(parents=True, exist_ok=True)
    require(not any((out/f).exists() for f in (FILE, PORTS)), "use a fresh directory")
    normal = build(tmp, 40)
    geo = compile_one(HERE/"geometry.cpp", tmp/"geometry")
    base, manifest = collect(parts, "k40", CASE, N, normal, geo)
    if (EVIDENCE/"k40.json").exists():
        exact(digest(base), digest((EVIDENCE/"k40.json").read_bytes()), "published K40 sweep")
    whole = tmp/"first63.seam"
    cmd = [str(normal), *CASE.args(), "--x-end", str(SPLIT), "--save", str(whole)]
    for i in range(PART):
        cmd += ["--merge", str(parts/f"{i:03d}.seam")]
    prefix = parse(subprocess.check_output(cmd))
    tail = manifest["pieces"][PART]
    last = (parts/f"{PART:03d}.seam").read_bytes()
    exact(digest(last), tail["receipt_sha256"], "ordinary tail")
    alternate, missing = read_variant(altered, tmp, False, last)
    other, masked = read_variant(other_folder, tmp, True, last)
    cuts = {
        "left": packet(whole.read_bytes(), CASE, PREFIX, SHARED, "right", prefix),
        "original": packet(last, CASE, LIMITS, SHARED, "left", tail["record"]),
        "without": missing, "other": masked,
    }
    contacts = json.dumps(cuts, allow_nan=False, separators=(",", ":")).encode() + b"\n"
    report = {
        "schema": "last-join-v1", "base_sha256": digest(base),
        "tail_boundary_sha256": digest(last[224:-32]),
        "contacts_sha256": digest(contacts), "prefix": prefix, "without": alternate,
        "other": other,
        "original_join": glue(prefix, tail["record"], cuts["left"], cuts["original"]),
        "altered_join": glue(prefix, alternate["record"], cuts["left"], cuts["without"]),
        "other_join": glue(prefix, other["record"], cuts["left"], cuts["other"]),
    }
    scan_paper(report, cuts, base, manifest, geo)
    create(out/PORTS, gzip.compress(contacts, mtime=0))
    create(out/FILE, encode(report))


def replay(root, tmp):
    geo = compile_one(HERE/"geometry.cpp", tmp/"geometry")
    report = parse((root/FILE).read_bytes())
    with gzip.open(root/PORTS, "rb") as stream:
        key = stream.read(16*1024**2)
        require(not stream.read(1), "oversized contacts file")
    exact(digest(key), report["contacts_sha256"], "contacts")
    scan_paper(report, parse(key), (root/"k40.json").read_bytes(),
               parse((root/"k40.manifest.json").read_bytes()), geo)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--parts", type=Path, help="64 full native slices for rebuilding the comparison")
    parser.add_argument("--altered", type=Path, help="output of one_edge.py")
    parser.add_argument("--other", type=Path, help="output of one_edge.py --other-ends")
    parser.add_argument("--out", type=Path, help="directory for regenerated contact data")
    parser.add_argument("--evidence", type=Path, default=EVIDENCE)
    opt = parser.parse_args()
    with tempfile.TemporaryDirectory() as folder:
        if any((opt.parts, opt.altered, opt.other, opt.out)):
            if not all((opt.parts, opt.altered, opt.other, opt.out)):
                parser.error("use --parts, --altered, --other and --out together")
            pack(opt.out, opt.parts, opt.altered, opt.other, Path(folder))
        else:
            replay(opt.evidence, Path(folder))
