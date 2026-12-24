"""Read a completed K34 receipt and project its machine-dependent fields for release."""
from __future__ import annotations

from datetime import datetime, timezone
import json
from pathlib import PurePosixPath
import re

import audit34 as a
from collect import load, preserve, safe  # noqa: E402
from verify import digest, equal, fingerprint, parse, require, subset  # noqa: E402

WINDOW_COMMIT = "204757e7f75a48ca180d95d3f253d56de4a89dd9"
WINDOW_HASH = "de2b82df1137837be0ed545e2cfa5746bb5e3c123321022700dda8fa5e56b7e3"
ARCHIVES = {
    "source.tgz": "beea1993ca8ebc919145cee30ef92f4b1c9c852a3bb728117401fd56822593bc",
    "windows.tgz": "ead4963be668a1608bd305ce6c40f026a100bdfae6ed5e305d90c7842d56c739",
    "uv.tar.gz": "6b52a47358deea1c5e173278bf46b2b489747a59ae31f2a4362ed5c6c1c269f7",
    "json-source.tar.gz": "d5b52a5b40d4d16602f285edf8a9301922300b0c979943362927b6b4ec9f34e3",
}
PACKET = dict(source_sha=a.REVISION, window_commit=WINDOW_COMMIT, k_sq=34, inner=101, outer=a.FULL,
              columns=67_091, tiles=3_535_361_206, controls=list(a.CONTROLS),
              purpose="separate origin census alongside the audited static annulus",
              status=a.STATUS, source_archive=ARCHIVES["source.tgz"])
INPUTS = (*ARCHIVES, "packet.json", "launch.sh", "measure.sh")
TOOLS = ("build/campaign_main_cuda", "build/cuda_vs_cpu_diff",
         "build/cpp_campaign_v2_build/test_source32_reduce", "verify/source32_check",
         "verify/tile_sample_check", "verify/span_cert_check", "verify/postflight_check", "expected", "four")
TIMES = ("start.utc", "controls.utc", "done.utc")
ROOT_FILES = (*TIMES, "packet.json", "input.sha256", "executables.sha256", "versions.log",
              "reducer.log", "disk.log", "overlap.log", "checker.log")
SITES = ("14015,93839", "14014,93839", "1024,65527", "1024,65528")
WINDOWS = ("expected.txt", "device.txt", *(f"{s}-{op}.log" for s in SITES for op in ("k5", "dump-tile")))
SCHEMA = "source34-receipt-v1"


def canonical(data):
    return (json.dumps(data, sort_keys=True, indent=2, allow_nan=False) + "\n").encode()


def timestamp(s):
    return datetime.strptime(s, "%Y-%m-%dT%H:%M:%SZ").replace(tzinfo=timezone.utc).timestamp()


def commands(mode, name, ro, wd=None):
    """The exact argument vectors in verification/source32/measure.py, in process order."""
    def path(key):
        return str(wd / key) if wd is not None else PurePosixPath(key).name

    def file(key):
        return path(f"receipt/{mode}/{name}/{key}")

    campaign = [path(TOOLS[0]), "--k-sq", "34", "--r-inner", "101", "--r-outer", str(ro),
                "--region", "full-octant", "--chunk-size", str(a.chunk_size(mode, ro)),
                "--telemetry", "audit", "--profile", file("profile.json"), "--no-early-exit",
                "--tile-sample-count", "512", "--sample-seed", str(a.seed(ro)),
                "--sample-manifest", file(a.MANIFEST), "--tile-sample-out", file(a.SAMPLES),
                "--exact-integer-bz", "--source34", "--source34-out", file(a.CENSUS)]
    if mode == "overlap":
        campaign.append("--overlap-compositor")
    if ro != a.FULL:
        campaign.extend(["--emit-span-cert-if-spanning", file(a.PATH)])
    args = {
        "campaign": campaign,
        "boundary": [path("measure-env/bin/python"), "-B",
                     path("src/tiles-maxxing/cpp-campaign-v2/scripts/bz_check.py"),
                     "--k-sq", "34", "--r-inner", "101", "--r-outer", str(ro)],
        "tile-sample": [path("verify/tile_sample_check"), "--manifest", file(a.MANIFEST),
                        "--samples", file(a.SAMPLES)],
    }
    if ro != a.FULL:
        args["span-cert"] = [path("verify/span_cert_check"), file(a.PATH)]
    args["census"] = [path("verify/source32_check"), "--k-sq", "34", "--outer", str(ro),
                      "--census", file(a.CENSUS), "--samples", file(a.SAMPLES)]
    if ro == a.FULL:
        args["postflight"] = [path("verify/postflight_check"), file("bundle.json"),
                              "--report", file("report.json")]
    return args


def files(mode, name, ro):
    entries = ["request.json", "profile.json", "measurement.json", a.CENSUS, a.SAMPLES, a.MANIFEST]
    entries.extend(["report.json", "bundle.json"] if ro == a.FULL else [a.PATH])
    for label in commands(mode, name, ro):
        entries.extend(f"{label}.{suffix}" for suffix in ("process.json", "stdout.log", "stderr.log"))
    return entries


def inventory(data):
    def verify_files(obj, names):
        equal(sorted(obj), sorted(names), "receipt inventory")
        for value in obj.values():
            fingerprint(value)

    original = data["original_sha256"]
    windows = data["window_sha256"]
    verify_files(original, ROOT_FILES)
    verify_files(windows, WINDOWS)
    all_files = {**original, **{"windows/" + k: v for k, v in windows.items()}}
    for case, row in zip(a.CASES, data["rows"], strict=True):
        hashes = row["original_sha256"]
        verify_files(hashes, files(*case))
        all_files.update({f"{case[0]}/{case[1]}/{k}": v for k, v in hashes.items()})
    return "".join(f"{v}  ./{k}\n" for k, v in sorted(all_files.items())).encode()


def checksum_list(values, names):
    expected = [PurePosixPath(n).name for n in names]
    equal(sorted(values), sorted(expected), "checksum names")
    return "".join(f"{fingerprint(values[k])}  {name}\n" for k, name in zip(expected, names)).encode()


def read_hashes(raw, names):
    entries = {}
    for line in raw.decode("ascii").splitlines():
        value, name = line.split("  ")
        entries[PurePosixPath(name).name] = value
    require(checksum_list(entries, names) == raw, "noncanonical checksum list")
    return entries


def read_versions(text, log):
    def exactly(pattern):
        matches = re.findall(pattern, text, re.MULTILINE)
        require(len(matches) == 1, "missing or ambiguous tool version")
        return matches[0]

    gpu, driver = exactly(r"^(NVIDIA GeForce RTX \d+), *([\d.]+),")
    python = exactly(r"^Python ([\d.]+)$")
    require(re.search(rb"^" + re.escape(python.encode()) + rb" [^\n]*(?:\n[^\n]*)? 1\.3\.0$",
                      log, re.MULTILINE), "independent boundary interpreter or mpmath version")
    return dict(gpu=gpu, driver=driver,
                nvcc=exactly(r"^Cuda compilation tools, release [\d.]+, V([\d.]+)$"),
                gxx=exactly(r"^g\+\+ .* ([\d.]+)$"), cmake=exactly(r"^cmake version ([\d.]+)$"),
                python=python, mpmath="1.3.0")


def check_header(data):
    subset(data, schema=SCHEMA, packet=PACKET, status=a.STATUS)
    fingerprint(data["measure_log_sha256"])
    hashes = data["original_sha256"]
    equal(digest(inventory(data)), data["evidence_sha256"], "original file list / digests")
    equal(digest(checksum_list(data["executables"], TOOLS)), hashes["executables.sha256"], "executables")
    equal(digest(checksum_list(data["inputs"], INPUTS)), hashes["input.sha256"], "inputs")
    packet_bytes = (json.dumps(PACKET, separators=(",", ":")) + "\n").encode()
    equal(digest(packet_bytes), hashes["packet.json"], "packet bytes")
    subset(data["inputs"], **ARCHIVES, **{"packet.json": hashes["packet.json"]})
    for file in ("expected.txt", "device.txt"):
        equal(data["window_sha256"][file], WINDOW_HASH, "weighted window output")
    for file in TIMES:
        equal(digest((data[file] + "\n").encode()), hashes[file], file)
    start, controls, done = (timestamp(data[file]) for file in TIMES)
    require(start < controls < done, "measurement timeline")
    versions = data["versions"]
    require(versions["gpu"] in a.ARCH and versions["python"].startswith("3.11."), "GPU or interpreter")
    equal(versions["mpmath"], "1.3.0", "boundary dependency")
    for key in ("driver", "nvcc", "gxx", "cmake", "python"):
        require(re.fullmatch(r"\d+(?:\.\d+)+", versions[key]), "invalid version")
    previous = start
    stop = data["rows"][0]["request"]["stop_unix"]
    require(type(stop) is int and stop > done, "receipt stop time")
    for case, row in zip(a.CASES, data["rows"], strict=True):
        req = row["request"]
        equal(req["stop_unix"], stop, "inconsistent stop time")
        t = a.clock(req["start_utc"])
        require(previous <= t <= done and ((t >= controls) if case[2] == a.FULL else (t < controls+1)),
                "case order or time")
        latest = row["progress_unix"][-1]
        require(latest <= (done if case[2] == a.FULL else controls), "progress after case end")
        previous = max(t, latest)


def check_tests(root):
    def text(name):
        return (root / name).read_text().strip()

    require(re.search(r"PASS source32 synthetic joins and retirements, 44 rejections, "
                      r"four complete disk comparisons$", text("reducer.log")), "weighted reducer tests")
    equal(text("overlap.log"), "One shared sample, ten inconsistent declarations rejected.", "coverage tests")
    for name, n in (("disk.log", 3), ("checker.log", 10)):
        require(re.search(rf"Ran {n} tests in [\d.]+s\s+OK$", text(name)), name)
    for site in SITES:
        i, j = map(int, site.split(","))
        k5 = text(f"windows/{site}-k5.log").splitlines()
        dump = text(f"windows/{site}-dump-tile.log").splitlines()
        equal(k5[-1], "cuda_vs_cpu_diff: 1 tile(s) matched K1-K5 full TileOp parity", "ordinary wire")
        equal(dump[-1], "cuda_vs_cpu_diff: 1 tile(s) matched debug dump", "compact primes")
        require(sum(bool(re.fullmatch(rf"DUMP_TILE global_idx=\d+ i={i} j={j} a_lo={i*256} b_lo={j*256} "
                                      r"prime_count=\d+ max_label=\d+ overflow=0 tile_flags=\d+", line))
                    for line in dump) == 1, "wrong debug window")


def progress(mode, ro, times):
    result = []
    for batch, (n, columns) in enumerate(a.batch_ends(mode, ro), 1):
        if batch == 1 or batch % 32 == 0:
            result.append(f"source34 progress batches={batch} ingested={n} columns={columns}")
    equal(len(times), len(result), "campaign progress count")
    require(all(type(t) is int for t in times) and times == sorted(times), "campaign timestamps")
    return "".join(f"{s} unix={t}\n" for s, t in zip(result, times)).encode()


def check_outputs(folder, profile, ro):
    lines = (folder / "campaign.stdout.log").read_text().splitlines()
    n = profile["tiles"]["active"]
    for line in ("K_SQ: 34", f"R_inner: 101, R_outer: {ro}", f"active tiles: {n}", f"produced tiles: {n}",
                 f"ingested tiles: {n}", "ingested columns: " + str(profile["tiles"]["columns_ingested"]),
                 "constants_hash: " + profile["hashes"]["constants"], "mr_witness_sha256: " + a.audit.FJ64,
                 "sample_manifest: " + profile["artifacts"]["sample_manifest_path"],
                 "tile_sample_out: " + profile["artifacts"]["tile_sample_path"],
                 f"tile_samples_written: {min(n, 512)}", f"sample_seed: {a.seed(ro)}", "sample_target_count: 512"):
        require(lines.count("  " + line) == 1, "campaign stdout")
    equal([x for x in lines if x.startswith("VERDICT:")], ["VERDICT: " + profile["verdict"]], "verdict")
    boundary = (folder / "boundary.stdout.log").read_text().strip().splitlines()
    equal(boundary[0], f"BZ check: R_inner=101 R_outer={ro} K=34 mpmath_dps=50", "boundary geometry")
    for side in ("I", "O"):
        values = profile["bz"][f"bz_{side.lower()}_candidates"]
        equal([s for s in boundary if s.startswith(f"BZ_{side}: candidate_count=")],
              [f"BZ_{side}: candidate_count={len(values)} candidates={values}"], "boundary candidates")
        require(boundary.count(f"BZ_{side}: gaussian_prime_norm_count=0") == 1, "boundary exclusions")
    equal(boundary[-1], "PASS: no Gaussian-prime norms found in BZ_I union BZ_O", "boundary result")


def check_bundle(folder, remote, profile):
    pf = a.audit.pf
    path = folder / "profile.json"
    shape = pf.build_row(profile, path, "audit", "audit", False)
    expected = pf.build_bundle(path, profile, shape, None, folder / a.MANIFEST, folder / a.SAMPLES,
                               None, folder / "campaign.stdout.log", {"returncode": 0})
    for entry in expected["artifacts"]:
        entry["path"] = str(remote / PurePosixPath(entry["path"]).name)
    expected["stdout"] = {"path": str(remote / "campaign.stdout.log")}
    require(canonical(expected) == (folder / "bundle.json").read_bytes(), "original postflight bundle")


def gather(root, dest, wd, mode, name, ro):
    folder = root / mode / name
    remote = wd / "receipt" / mode / name
    hashes = {f: digest((folder / f).read_bytes()) for f in files(mode, name, ro)}
    profile = load(folder / "profile.json")
    manifest = load(folder / a.MANIFEST)
    request = load(folder / "request.json")
    result = load(folder / "measurement.json")
    raw = commands(mode, name, ro, wd)
    public = commands(mode, name, ro)
    equal(profile["command"], raw["campaign"], "profile command")
    equal(request["command"], raw["campaign"], "request command")
    processes = {}
    for label, argv in raw.items():
        proc = load(folder / (label + ".process.json"))
        subset(proc, command=argv, returncode=0)
        processes[label] = dict(proc, command=public[label])
    paths = dict(sample_manifest_path=str(remote / a.MANIFEST), tile_sample_path=str(remote / a.SAMPLES),
                 span_cert_path="" if ro == a.FULL else str(remote / a.PATH))
    equal(profile["artifacts"], paths, "profile artifact references")
    subset(profile["stats_v2"], **paths)
    equal(manifest["artifacts"], dict(tile_sample_path=str(remote / a.SAMPLES)), "manifest references")
    check_outputs(folder, profile, ro)
    if ro == a.FULL:
        check_bundle(folder, remote, profile)
    else:
        preserve(dest, (folder / a.PATH).read_bytes(), "path")
    preserve(dest, (folder / a.CENSUS).read_bytes(), "census")
    preserve(dest, (folder / a.SAMPLES).read_bytes(), "samples")
    # Keep the normalized command, stats and trace. Drop no original file digest.
    profile["command"] = request["command"] = public["campaign"]
    for key, path in paths.items():
        profile["stats_v2"][key] = profile["artifacts"][key] = PurePosixPath(path).name
    manifest["artifacts"]["tile_sample_path"] = a.SAMPLES
    stderr = (folder / "campaign.stderr.log").read_text()
    return dict(mode=mode, id=name, original_sha256=hashes, manifest=manifest, measurement=profile,
                request=request, processes=processes, seed_decimal=str(manifest["seed"]),
                progress_unix=[int(t) for t in re.findall(r" unix=(\d+)$", stderr, re.MULTILINE)],
                report=load(folder / "report.json") if ro == a.FULL else None,
                disk_count=result["disk_count"], external_wall_seconds=result["measured_wall"])


def collect(src, inputs, dest):
    """Validate a local extraction. Never open a path named by an incoming checksum or command."""
    root = src / "receipt"
    require(root.is_dir() and not root.is_symlink(), "missing regular receipt directory")
    for name in ("measure.log", "evidence.sha256", "return.code"):
        require((src / name).is_file() and not (src / name).is_symlink(), "missing regular " + name)
    require((src / "return.code").read_bytes() == b"0\n", "unsuccessful measurement")
    files_seen = {}
    for file in root.rglob("*"):
        require(not file.is_symlink() and (file.is_file() or file.is_dir()), "unexpected receipt entry")
        if file.is_file():
            files_seen[file.relative_to(root).as_posix()] = digest(file.read_bytes())
    evidence = (src / "evidence.sha256").read_bytes()
    actual = "".join(f"{v}  ./{k}\n" for k, v in sorted(files_seen.items())).encode()
    require(actual == evidence, "raw checksum or file set mismatch")
    require((root / "input.sha256").read_bytes() == inputs.read_bytes(), "staged packet checksums")
    log = (src / "measure.log").read_bytes()
    require(log.endswith(b"COMPLETE\n") and b"PASS all 4 weighted GPU windows, including 512 group slots\n" in log,
            "missing completion or four-window result")
    for r in a.CONTROLS:
        require(f"Serial and overlapped controls identical {r}\n".encode() in log, "missing control result")
    printed = [parse(line) for line in log.splitlines() if line.startswith(b'{"case":')]
    equal(printed, [load(root / mode / name / "measurement.json") for mode, name, _ in a.CASES],
          "printed measurement order and summaries")
    check_tests(root)
    first = load(root / "serial/r478/request.json")
    wd = PurePosixPath(first["command"][0]).parents[1]
    require(wd.is_absolute() and ".." not in wd.parts, "invalid campaign directory")
    data = dict(schema=SCHEMA, status=a.STATUS, packet=load(root / "packet.json"),
                versions=read_versions((root / "versions.log").read_text(), log),
                inputs=read_hashes(inputs.read_bytes(), INPUTS),
                executables=read_hashes((root / "executables.sha256").read_bytes(), TOOLS),
                original_sha256={k: files_seen[k] for k in ROOT_FILES},
                window_sha256={k: files_seen["windows/" + k] for k in WINDOWS},
                evidence_sha256=digest(evidence), measure_log_sha256=digest(log),
                rows=[gather(root, dest, wd, *case) for case in a.CASES],
                **{name: (root / name).read_text().strip() for name in TIMES})
    check_header(data)
    require(inventory(data) == evidence, "unexpected receipt file")
    preserve(dest, (root / "windows/expected.txt").read_bytes(), "windows")
    raw = canonical(data)
    safe(raw)
    (dest / "records.json").write_bytes(raw)
