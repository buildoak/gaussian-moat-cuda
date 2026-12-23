"""Restore the measured campaign_main_cuda sources and match the December records.

Offline. Reads the checkout, writes only on --write to a fresh directory.
No compiler or GPU is needed. No build or campaign commands are executed.
"""
import argparse
import csv
import gzip
import hashlib
import json
from pathlib import Path
import re
import shlex

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
CPU = "tiles-maxxing/cpp-campaign-v2/"
GPU = "tiles-maxxing/cuda-campaign-v2-sqrt-36/"
ORDINARY = HERE.parent / "release/measurements"
CENSUS = HERE.parent / "source32/measurements"
GROUPS = ("spread", "a100", "k40", "replay32", "census")


def check(ok, context):
    if not ok:
        raise ValueError(f"mismatch in {context}")


def digest(data):
    return hashlib.sha256(data).hexdigest()


def table(name):
    with (HERE / name).open(encoding="utf-8", newline="") as fh:
        return list(csv.DictReader(fh))


def apply(files, patch):
    """Apply these same-name, zero-context text hunks at their exact line numbers."""
    # The old CMake file gives one unrelated test a fixed, absolute output path.
    # The package names the root symbolically. No test or patch command is run.
    text = (HERE / patch).read_bytes().replace(b"@POSIX_ROOT@", b"/")
    lines = text.splitlines(keepends=True)
    result = files.copy()
    i = 0
    while i < len(lines):
        check(lines[i].startswith(b"--- a/"), patch)
        name = lines[i][6:].decode().rstrip("\n")
        check(name in files and lines[i + 1] == f"+++ b/{name}\n".encode(), patch)
        src = files[name].splitlines(keepends=True)
        dst = []
        pos = 0
        i += 2
        while i < len(lines) and lines[i].startswith(b"@@ "):
            m = re.fullmatch(rb"@@ -(\d+)(?:,(\d+))? \+(\d+)(?:,(\d+))? @@\n", lines[i])
            check(m, name)
            start, remove, target, add = map(int, m.groups(default=b"1"))
            start -= int(remove > 0)
            target -= int(add > 0)
            check(pos <= start <= len(src) - remove, name)
            dst.extend(src[pos:start])
            check(len(dst) == target, name)
            pos = start + remove
            i += 1
            check(lines[i:i+remove] == [b"-" + x for x in src[start:pos]], name)
            i += remove
            for line in lines[i:i+add]:
                check(line.startswith(b"+"), name)
                dst.append(line[1:])
            i += add
        result[name] = b"".join(dst + src[pos:])
    return result


def sources(root):
    specs = table("sources.csv")
    names = {r["path"] for r in specs}
    check(len(specs) == len(names) == 63, "source list")
    for name in names:
        check(name.startswith((CPU, GPU)) and ".." not in Path(name).parts, name)
    files = {name: (root / name).read_bytes() for name in names}
    for row in specs:
        check(digest(files[row["path"]]) == row["release"], row["path"])
    versions = {}
    for kind, count in (("census", 63), ("ordinary", 57)):
        changed = apply(files, f"to-{kind}.patch")
        out = {}
        for row in specs:
            name, value = row["path"], row[kind]
            if value == "-":
                continue
            want = digest(files[name]) if value == "=" else value
            check(digest(changed[name]) == want, f"{kind} {name}")
            out[name] = changed[name]
        check(len(out) == count, kind)
        versions[kind] = files = out
    return versions


def command(row, counting):
    m = row["measurement"]
    r = m["radii"]
    args = ["campaign_main_cuda", "--k-sq", str(r["k_sq"]),
            "--r-inner", str(r["r_inner"]), "--r-outer", str(r["r_outer"]),
            "--region", "full-octant", "--chunk-size", "200000",
            "--telemetry", "audit", "--profile", "profile.json", "--no-early-exit",
            "--tile-sample-count", "512", "--sample-seed", row["seed_decimal"],
            "--sample-manifest", "samples.manifest.json", "--tile-sample-out", "samples.tiles.jsonl"]
    if not counting and m["verdict"] == "SPANNING":
        args.extend(["--emit-span-cert", "span-cert.json"])
    args.append("--exact-integer-bz")
    if counting:
        args.extend(["--source32", "--source32-out", "source32.json"])
        if not row["id"].startswith("replay32-"):
            args.extend(["--emit-span-cert-if-spanning", "span-cert.json"])
    return args


def check_payloads(row, counting):
    hashes = row["original_sha256"]
    check(("span-cert.json" in hashes) == (row["measurement"]["verdict"] == "SPANNING"), "path")
    check(("source32.json" in hashes) == counting, "census")
    for name, kind in (("samples.tiles.jsonl", "samples"), ("span-cert.json", "path"),
                       ("source32.json", "census")):
        if name not in hashes:
            continue
        key = hashes[name]
        check(re.fullmatch("[0-9a-f]{64}", key), name)
        # The long counting and ordinary scans store their shared samples once.
        folder = CENSUS if counting else ORDINARY
        if counting and kind == "samples" and row["id"].startswith("replay32-"):
            folder = ORDINARY
        raw = gzip.decompress((folder / f"{key}.{kind}.gz").read_bytes())
        check(digest(raw) == key, name)
        if kind == "path" and not counting:
            witness = HERE.parent / "witnesses/k36-r80000000-w15782.json"
            check(raw == witness.read_bytes(), witness.name)


def match():
    static = json.loads((ORDINARY / "records.json").read_bytes())
    census = json.loads((CENSUS / "records.json").read_bytes())
    builds = table("builds.csv")
    check(tuple(x["group"] for x in builds) == GROUPS, "build list")
    index = {}
    for build in builds:
        group = build["group"]
        counting = group == "census"
        check(build["program"] == ("census" if counting else "ordinary"), group)
        for row in census if counting else static[group]["rows"]:
            key = group + "/" + row["id"]
            m = row["measurement"]
            exe = (row["executable_sha256"] if counting else
                   static[group]["binaries_sha256"]["campaign_main_cuda"])
            check(exe == build["campaign_main_cuda_sha256"], key)
            check(build["revision"] == m["build"]["commit"] and build["arch"] == m["build"]["cuda_arch"]
                  and build["gpu"] == m["device"]["name"] and int(build["k_sq"]) == m["radii"]["k_sq"], key)
            t = m["tiles"]
            check(t["ingested"] == t["produced"] == t["active"] and not m["early_exit_enabled"]
                  and not m["early_exit_taken"] and m["region"] == "full-octant"
                  and m["bz"]["clean"] and not m["bz"]["override_used"]
                  and not any(m["overflow_counters"].values()) and not any(m["host_tileop_counters"].values()), key)
            check_payloads(row, counting)
            check(key not in index, key)
            index[key] = (build, row, command(row, counting))
    listing = table("rows.csv")
    check(len(listing) == len(index) == 19, "scan count")
    seen = set()
    for entry in listing:
        key = entry["group"] + "/" + entry["row"]
        check(key in index and key not in seen, key)
        seen.add(key)
        build, row, args = index[key]
        m = row["measurement"]
        check(entry["profile_sha256"] == row["original_sha256"]["profile.json"]
              and digest("\0".join(args).encode()) == entry["arguments_sha256"]
              and all(int(entry[k]) == m["radii"][k] for k in ("r_inner", "r_outer"))
              and m["verdict"] == entry["verdict"] and int(entry["tiles"]) == m["tiles"]["active"]
              and float(entry["engine_s"]) == m["timings_seconds"]["total"], key)
    return index


def isolated(files):
    """Omit other executables and tests whose sources are outside this archive."""
    out = files.copy()
    for prefix in (CPU, GPU):
        path = prefix + "CMakeLists.txt"
        data = out[path]
        out[path + ".original"] = data
        if prefix == CPU:
            data = data.split(b"add_executable(campaign_main apps/")[0]
            data = re.sub(rb"  add_executable\(test_source32_reduce .*?\n  target_link_libraries\(test_source32_reduce .*?\n", b"", data)
        else:
            data = (data[:data.index(b"add_executable(cuda_vs_cpu_diff")] +
                    data[data.index(b"add_executable(campaign_main_cuda"):data.index(b"add_library(cuda_lb_source")])
        out[path] = data
    return out


def show(build, row, args, isolated_build):
    print("Source revision", build["revision"])
    print("Recorded executable SHA-256", build["campaign_main_cuda_sha256"])
    for name, value in row["original_sha256"].items():
        print(name, value)
    if not isolated_build:
        print("Recorded arguments with paths reduced to file names")
        print(shlex.join(args))
        return
    print("Example from the root of the isolated tree in a fresh build and output directory")
    flags = ["cmake", "-S", GPU.rstrip("/"), "-B", "build", "-DCMAKE_BUILD_TYPE=Release",
             "-DK_SQ=" + build["k_sq"], "-DCMAKE_CUDA_ARCHITECTURES=" + build["arch"][3:],
             "-DGAUSSIAN_MOAT_GIT_COMMIT=rebuild-" + build["revision"]]
    if build["program"] == "census":
        flags.append("-DSOURCE32=ON")
    print(shlex.join(flags))
    print("cmake --build build --target campaign_main_cuda")
    print("mkdir output && (cd output && " + shlex.join(["../build/" + args[0], *args[1:]]) + ")")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--case", help="group/row from rows.csv, e.g. spread/k36-span")
    parser.add_argument("--write", type=Path, help="write only the selected variant into a new directory")
    parser.add_argument("--isolate", action="store_true", help="also trim unrelated build targets")
    parser.add_argument("--records-only", action="store_true",
                        help="check the saved measurements without reconstructing program sources")
    args = parser.parse_args()
    if args.records_only and args.write:
        parser.error("--records-only cannot write reconstructed source")
    if (args.write and not args.case) or (args.isolate and not args.write):
        parser.error("--write needs --case and --isolate needs --write")
    for line in (HERE / "SHA256SUMS").read_text(encoding="utf-8").splitlines():
        expected, name = line.split("  ", 1)
        check(digest((HERE / name).read_bytes()) == expected, name)
    if args.records_only:
        versions = {}
    else:
        if not (ROOT / CPU / "include/campaign/fj64_table.h").is_file() or not (
                ROOT / GPU / "include/cuda_campaign/fj64_table.cuh").is_file():
            parser.error("Restore the external FJ64 input per distribution/README.md or use "
                         "--records-only to inspect measurements without source reconstruction.")
        versions = sources(ROOT)
    index = match()
    if args.records_only:
        print("Matched 5 recorded builds and 19 records. Program sources were not reconstructed.")
    else:
        print("Verified 57 ordinary and 63 census source files, 5 builds and 19 records.")
    if not args.case:
        return
    if args.case not in index:
        parser.error("choose one of " + ", ".join(index))
    build, row, command_args = index[args.case]
    variant = build["program"]
    print("Case", args.case, "on", build["gpu"], "with", variant, "reports")
    saved = next(x for x in table("rows.csv") if x["group"] + "/" + x["row"] == args.case)
    for field in ("r_inner", "r_outer", "tiles", "verdict", "engine_s"):
        print(field, saved[field])
    if args.write:
        dest = args.write.resolve()
        if dest.is_relative_to(ROOT) or args.write.is_symlink():
            parser.error("choose a fresh directory outside the repository")
        files = versions[variant]
        if args.isolate:
            files = isolated(files)
        dest.mkdir()
        for name, data in files.items():
            p = dest / name
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_bytes(data)
        print("Wrote", variant, "with isolated build targets" if args.isolate else "with original build files")
    show(build, row, command_args, args.isolate)


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError) as error:
        raise SystemExit(str(error)) from error
