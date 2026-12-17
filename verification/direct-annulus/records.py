"""Strict checks for direct-coordinate run records, independent of campaign code."""
from __future__ import annotations

from dataclasses import dataclass
from datetime import datetime, timezone
from functools import lru_cache
from hashlib import sha256
import json
from math import isfinite, isqrt
import os
from pathlib import Path
import re
import shutil
import subprocess
from typing import Any

HERE = Path(__file__).resolve().parent
EVIDENCE = HERE / "evidence"
SOURCE = ("direct.cpp", "seam.hpp", "sha256.hpp")
SHARED = "aaf98da968936a6d8bb995f55086fb9335327c13163c358db8c8a56a46186662"
ORIGINAL = "a580bafc93c47ae3d3dbed11d06215f3312400292cc2e5dfac60200b6a310cdb"
PATCH = "e8b863744079536384401ebb3d23fbdff26625562cd52dc72246c5e34915f351"
CUTOFF = 4096
COUNTS = (
    "lattice_sites", "odd_offaxis_sites", "fermat_tests", "axis_primes",
    "diagonal_primes", "vertices", "edges", "components", "inner_sites",
    "outer_sites", "sum_x", "sum_y", "mixed_moment_mod2_64",
)
MAXIMUM = "max_inner_connected_norm_sq"
MOD = 2**64


@dataclass(frozen=True)
class Case:
    k: int
    inner: int
    outer: int
    nested: tuple[int, ...] = ()

    @property
    def stop(self) -> int:
        return isqrt(self.outer**2 // 2) + 1

    def interval(self, i: int, count: int) -> tuple[int, int]:
        require(0 <= i < count <= 4096, "invalid chunk number")
        return self.stop*i // count, self.stop*(i+1) // count

    def args(self) -> list[str]:
        args = ["--inner", str(self.inner), "--outer", str(self.outer), "--cutoff", str(CUTOFF)]
        for radius in self.nested:
            args += ["--nested", str(radius)]
        return args


CASES = {
    "demo": Case(36, 981, 1948, (1234,)),
    "demo40": Case(40, 981, 1948, (1234,)),
    "high": Case(36, 80000000, 80015790, (80015782, 80015788)),
    "lower": Case(36, 72739560, 72772328),
    "edge32768": Case(36, 66869528, 66902296),
    "edge65536": Case(36, 66869528, 66935064, (66902296,)),
    "k40": Case(40, 855000001, 855262145),
}


def require(ok: bool, reason: str) -> None:
    if not ok:
        raise ValueError(reason)


def exact(actual: Any, expected: Any, label: str) -> None:
    # Reject JSON booleans and floats masquerading as integers.
    require(json.dumps(actual, sort_keys=True, allow_nan=False) ==
            json.dumps(expected, sort_keys=True, allow_nan=False), f"mismatch in {label}")


def digest(data: bytes) -> str:
    return sha256(data).hexdigest()


def fingerprint(value: str) -> None:
    require(isinstance(value, str) and bool(re.fullmatch("[0-9a-f]{64}", value)), "bad SHA-256")


def unique(fields: list[tuple[str, Any]]) -> dict:
    obj = dict(fields)
    require(len(obj) == len(fields), "duplicate JSON key")
    return obj


def parse(data: bytes) -> dict:
    result = json.loads(data, object_pairs_hook=unique)
    require(type(result) is dict, "expected a JSON object")
    return result


def checksums(path: Path) -> dict[str, str]:
    result = {}
    for line in path.read_text().splitlines():
        item = re.fullmatch(r"([0-9a-f]{64}) [ *](.+)", line)
        require(item is not None, f"invalid checksum line in {path.name}")
        key = Path(item[2]).name
        require(key and key not in result, f"duplicate checksum for {key}")
        result[key] = item[1]
    return result


def source_check() -> None:
    expected = checksums(HERE / "chunks.sha256")
    require(set(expected) == set(SOURCE) | {
        "build.sh", "test.sh", "test_direct.cpp", "test_seams.py", "CHECKPOINTS.md",
    }, "incomplete shared archive index")
    for name, value in expected.items():
        exact(digest((HERE/name).read_bytes()), value, name)
    exact(digest(b"".join((HERE/p).read_bytes() for p in SOURCE)), SHARED, "shared source")
    exact(digest((EVIDENCE/"k36-original.patch").read_bytes()), PATCH, "original source delta")


def original_source(folder: Path) -> Path:
    source_check()
    target = folder / "independent36.cpp"
    subprocess.run(["patch", "-s", "-f", "-o", str(target), str(HERE/"direct.cpp"),
                    str(EVIDENCE/"k36-original.patch")], check=True, cwd=folder)
    exact(digest(target.read_bytes()), ORIGINAL, "reconstructed K36 source")
    return target


def compile_one(source: Path, dest: Path) -> Path:
    subprocess.run([os.environ.get("CXX", "c++"), "-std=c++17", "-O3", "-DNDEBUG", "-pthread",
                    "-Wall", "-Wextra", "-Werror", "-Wconversion", "-Wshadow",
                    str(source), "-o", str(dest)], check=True)
    return dest


def build(folder: Path, k: int, original: bool = False) -> Path:
    source_check()
    if original:
        require(k == 36, "the original executable supports K36 only")
        return compile_one(original_source(folder), folder/"initial36")
    for name in (*SOURCE, "build.sh"):
        shutil.copyfile(HERE/name, folder/name)
    out = subprocess.check_output(["sh", "build.sh", str(k)], cwd=folder, text=True)
    exact(out.strip(), f"Source SHA-256 {SHARED}", "compiled source identity")
    return folder/f"direct{k}"


@lru_cache(maxsize=32)
def axis(inner: int, outer: int) -> int:
    # Independent segmented rational sieve for the imaginary axis.
    keep = bytearray([1]) * (outer-inner+1)
    for d in range(2, isqrt(outer)+1):
        start = max(d*d, ((inner+d-1)//d)*d)
        if start <= outer:
            keep[start-inner::d] = bytes((outer-start)//d+1)
    return sum(keep[(3-inner) % 4::4])


def member(case: Case, x: int, y: int) -> bool:
    if x == 0:
        return y % 4 == 3 and all(y % d for d in range(2, isqrt(y)+1))
    if x == y:
        return x == 1
    n = x*x + y*y
    dmax = min(CUTOFF, case.inner**2-1)
    return (n % 2 == 1 and all(n % d for d in range(3, dmax+1, 2))
            and pow(2, n-1, n) == 1)


def limit(k: int, outer: int) -> int:
    return outer*outer + k - isqrt(4*k*outer*outer)


def check_record(obj: dict, case: Case, geo: Path,
                 bounds: tuple[int, int] | None = None) -> None:
    first, stop = bounds or (0, case.stop)
    require(0 <= first < stop <= case.stop, "bad interval")
    full = (first, stop) == (0, case.stop)
    meta = {
        "schema": f"direct{case.k}-superset-v1", "k_sq": case.k,
        "inner": case.inner, "outer": case.outer, "cutoff": CUTOFF,
        "effective_cutoff": min(CUTOFF, case.inner**2-1), "fermat_base": 2,
        "x_begin": first, "x_end": stop, "full_x_end": case.stop,
        "scope": "FULL" if full else "SLICE",
    }
    require(set(obj) == set(meta) | set(COUNTS) | {
        MAXIMUM, "farthest", "result", "first_outer_without_candidate_crossing", "nested",
    }, "wrong record fields")
    exact({k: obj[k] for k in meta}, meta, "geometry or scope")
    for field in (*COUNTS, MAXIMUM):
        require(type(obj[field]) is int and obj[field] >= 0, f"invalid {field}")
    census = parse(subprocess.check_output(
        [str(geo), str(case.inner), str(case.outer), str(first), str(stop)]))
    exact(census, {k: obj[k] for k in ("x_begin", "x_end", "lattice_sites", "odd_offaxis_sites")},
          "independent disk census")
    exact(obj["axis_primes"], axis(case.inner, case.outer) if first == 0 else 0, "axis census")
    diagonal = int(case.inner == 1 and first <= 1 < stop)
    exact(obj["diagonal_primes"], diagonal, "diagonal census")
    n, components, tests = obj["vertices"], obj["components"], obj["fermat_tests"]
    offaxis = n - obj["axis_primes"] - diagonal
    require(0 <= offaxis <= tests <= obj["odd_offaxis_sites"], "sieve counts")
    require(obj["inner_sites"] + obj["outer_sites"] <= n, "collar counts")
    require(int(n > 0) <= components <= n, "component count")
    require(n-components <= obj["edges"] <= (56 if case.k == 36 else 64)*n, "edge count")
    require(first*n <= obj["sum_x"] <= (stop-1)*n and
            obj["sum_x"] <= obj["sum_y"] <= n*case.outer, "coordinate sums")
    require((obj["sum_x"]+obj["sum_y"]) % 2 == (n-diagonal) % 2, "coordinate parity")
    moment = obj["mixed_moment_mod2_64"]
    require(moment < MOD and moment % 4 == (2*(n-diagonal)) % 4, "mixed moment")
    top, p = obj[MAXIMUM], obj["farthest"]
    if obj["inner_sites"]:
        require(type(p) is list and len(p) == 2 and all(type(t) is int for t in p),
                "bad maximizing point")
        x, y = p
        require(first <= x < stop and x <= y and case.inner**2 <= top <= case.outer**2
                and x*x+y*y == top and member(case, x, y), "invalid reported maximum")
    else:
        require(p is None and top == 0, "unreachable maximum")
    crossing = top >= limit(case.k, case.outer)
    if crossing:
        require(obj["outer_sites"] > 0, "crossing without an outer mark")
    expected = "INCONCLUSIVE_SUPERGRAPH_CROSSING" if crossing else "NO_CROSSING_IN_SUPERGRAPH"
    exact(obj["result"], expected if full else "SLICE_ONLY", "result")
    nested = [{"outer": r, "threshold_sq": limit(case.k, r),
               "candidate_crossing": top >= limit(case.k, r)}
              for r in sorted(set((*case.nested, case.outer)))] if full else []
    exact(obj["nested"], nested, "nested thresholds")
    first_clear = None
    if full and not crossing:
        first_clear = next(r for r in range(case.inner+13, case.outer+1)
                           if top < limit(case.k, r))
    exact(obj["first_outer_without_candidate_crossing"], first_clear, "first clear radius")


def check_machine(host: dict) -> None:
    required = {"machine", "jobs", "slab"}
    optional = {"cpu", "compiler", "binary_sha256", "started_utc", "finished_utc"}
    require(required <= host.keys() <= required | optional, "invalid machine fields")
    require(type(host["machine"]) is str and
            bool(re.fullmatch("[a-zA-Z0-9-]{1,40}", host["machine"])), "machine label")
    for key, lo, high in (("jobs", 1, 512), ("slab", 6, 4096)):
        require(type(host[key]) is int and lo <= host[key] <= high, f"invalid {key}")
    for field in ("cpu", "compiler"):
        if field in host:
            v = host[field]
            require(type(v) is str and v.isprintable() and 0 < len(v) <= 160,
                    f"invalid {field}")
    if "binary_sha256" in host:
        fingerprint(host["binary_sha256"])
    stamps = []
    for key in ("started_utc", "finished_utc"):
        if key in host:
            stamp = datetime.fromisoformat(host[key].replace("Z", "+00:00"))
            require(stamp.tzinfo == timezone.utc, f"{key} must be UTC")
            stamps.append(stamp)
    if len(stamps) == 2:
        require(stamps[0] <= stamps[1], "inverted timing")


def check_timing(timing: dict, obj: dict, host: dict) -> None:
    require(set(timing) == {"slabs", "elapsed_s", "cpu_s", "peak_mib"}, "timing fields")
    width, capacity = obj["x_end"] - obj["x_begin"], host["slab"]
    slabs, tail = divmod(width, capacity)
    exact(timing["slabs"], slabs+int(tail >= 6), "slab count")
    for key in ("elapsed_s", "cpu_s", "peak_mib"):
        v = timing[key]
        require(type(v) in (int, float) and isfinite(v) and v >= 0, f"invalid {key}")


def read_timing(raw: bytes, obj: dict, host: dict) -> dict:
    lines = [line for line in raw.decode().splitlines() if line.startswith("slabs=")]
    require(bool(lines), "missing final timing")
    pairs = [tuple(pair.split("=", 1)) for pair in lines[-1].split()]
    t = unique(pairs)
    for label, value in (("next_x", obj["x_end"]), ("sites", obj["lattice_sites"]),
                         ("vertices", obj["vertices"]), ("max_norm2", obj[MAXIMUM])):
        exact(t[label], str(value), f"log {label}")
    stats = {"slabs": int(t["slabs"]), "elapsed_s": float(t["elapsed_s"]),
             "cpu_s": float(t["cpu_s"]), "peak_mib": float(t["peak_MiB"])}
    check_timing(stats, obj, host)
    return stats


def original_bytes(obj: dict) -> bytes:
    """Reconstruct the exact C++ output to check compactly stored chunk hashes."""
    groups = [
        ("schema", "k_sq", "inner", "outer", "cutoff", "effective_cutoff", "fermat_base"),
        ("x_begin", "x_end", "full_x_end", "scope"),
        COUNTS[:5], COUNTS[5:10], COUNTS[10:], (MAXIMUM, "farthest"),
        ("first_outer_without_candidate_crossing",), ("result", "nested"),
    ]
    ordered = dict(obj)
    ordered["nested"] = [{k: row[k] for k in ("outer", "threshold_sq", "candidate_crossing")}
                         for row in obj["nested"]]
    chunks = [json.dumps({k: ordered[k] for k in names}, separators=(",", ":"))[1:-1]
              for names in groups]
    return ("{\n  " + ",\n  ".join(chunks) + "\n}\n").encode()
