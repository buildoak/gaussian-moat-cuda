"""Translate two pairs of recorded letters into proposed Lean data.

Every fact about the resulting graphs and packets must be checked in Lean.
The hashes and the comparison of the devices concern empirical provenance.
"""
from __future__ import annotations

from dataclasses import dataclass
import gzip
from hashlib import sha256
import json
from pathlib import Path
import re

HERE = Path(__file__).resolve().parent
MEASURE = HERE.parents[1] / "paper/evidence/release/measurements"
REV = "9380e08b4d708d683f4cd5c57147b9548f88840f"
CAPTURES = {
    "NVIDIA GeForce RTX 4090": "eda997b176eb8a2304377dec28758165e0c5907561b0c1230dac134d6af11d89",
    "NVIDIA A100-SXM4-80GB": "5022035b4d1d8e6e869454992394d2eff914a57e29b0532266f5dee920719765",
}
FACES = ("bottom", "top", "left", "right")


@dataclass(frozen=True)
class Spec:
    name: str
    key: str
    module: str
    column: int
    sites: int
    groups: int
    edges: int
    labels: int
    counts: tuple[int, int, int, int]
    strips: tuple[int, int, int, int]
    distinct: int
    digest: str


T = Spec("T", "T", "Farm", 78124, 2506, 120, 4850, 53, (22, 21, 16, 16),
         (118, 128, 126, 112), 461, "de296447702b2a0b51a0d6ca716b6ddea44bfdfa4f9fb82aee30dbd552ff7e48")
U = Spec("U", "right", "East", 78125, 2540, 87, 4987, 40, (25, 15, 16, 10),
         (107, 125, 112, 125), 442, "68f3d4e87329be7fab6b2b6dc68b296bf46d46566928caa54555d47dc8943363")


def require(cond, message):
    if not cond:
        raise ValueError(message)


def read(spec=T):
    records = []
    for device, digest in CAPTURES.items():
        raw = gzip.decompress((MEASURE / (digest + ".capture.gz")).read_bytes())
        require(sha256(raw).hexdigest() == digest, "changed capture")
        capture = json.loads(raw)
        require(capture["commit"] == REV, "unexpected build")
        t, = (t for t in capture["tiles"] if t["name"] == spec.key)
        require(t.pop("device") == device, "wrong device")
        records.append(t)
    a, b = records
    require(a == b, "different intermediate results or letters")
    require(a["origin"] == [spec.column * 256, 70206976] and a["index"] == [spec.column, 274246]
            and a["radii"] == [73000000, 73008192], "wrong farm")
    require(a["dispatch_report"] == a["debug_report"] == a["cpu_report"], "different letters")
    require(sha256(bytes(a["dispatch_report"])).hexdigest() == spec.digest, "wrong letter")
    bits = [0] * (269 * 9)
    for k in a["prime_pos"]:
        y, x = divmod(k, 269)
        bits[9*y + x//32] |= 1 << (x % 32)
    require(bits == a["bitmap"], "bitmap disagrees with sites")
    return a


def values(t, spec=T):
    """Pack one number per site. Check each field fits before shifting."""
    rows = [0] * spec.sites

    def field(items, shift, bits):
        require(len(items) == spec.sites and all(type(k) is int and 0 <= k < 2**bits
                                                for k in items), "bad field")
        for i, k in enumerate(items):
            rows[i] |= k << shift

    field(t["prime_pos"], 0, 17)
    field(t["halo_roots"], 17, 12)
    field([t["labels_by_root"][r] for r in t["halo_roots"]], 29, 7)
    reps = {}
    require(len(t["faces"]) == 4, "wrong face count")
    for n, (f, sub) in enumerate(zip(FACES, t["faces"])):
        indices = sub["indices"]
        roots = dict(zip(indices, sub["roots"], strict=True))
        # Diagnostics scan roots by site ID. The packet sorts by (along, depth).
        reps[f] = [row[2] for row in sorted(sub["representatives"])]
        ordinal = {roots[i]: k for k, i in enumerate(reps[f], 1)}
        require(len(ordinal) == len(reps[f]) == spec.counts[n], "wrong number of ports")
        field([ordinal[roots[i]] if i in roots else 0 for i in range(spec.sites)], 36 + 6*n, 6)
    return rows, reps


def point(t, i):
    y, x = divmod(t["prime_pos"][i], 269)
    return t["origin"][0] - 6 + x, t["origin"][1] - 6 + y


def chunks(rows):
    """Keep each literal small and the cost of random access logarithmic."""
    packed = [sum(k << (64*j) for j, k in enumerate(rows[i:i+32]))
              for i in range(0, len(rows), 32)]

    def tree(a, b, indent="  "):
        if a+1 == b:
            return indent + hex(packed[a])
        mid = (a+b) // 2
        return (f"{indent}if i < {32*mid} then\n" + tree(a, mid, indent + "  ")
                + f"\n{indent}else\n" + tree(mid, b, indent + "  "))
    return tree(0, len(packed))


def literal(items, size):
    return "[" + ",\n   ".join(", ".join(map(str, items[i:i+size]))
                               for i in range(0, len(items), size)) + "]"


def write(directory, spec, part, **extra):
    x = spec.column * 256 - 6
    lo, hi = x*x + 70206970**2, (x+268)**2 + 70207238**2
    data = dict(M=spec.module, TILE=spec.name, COL=spec.column, X=x, ORIGIN=x+6, FAR=x+268,
                LO=lo, HI=hi, GAP=lo-73000000**2-36, N=spec.sites, EDGES=spec.edges,
                GROUPS=spec.groups, KEPT=spec.labels, SEATS=sum(spec.counts),
                RIM=spec.distinct, TAGS=sum(spec.strips), TWICE=sum(spec.strips)-spec.distinct,
                **dict(zip(("B", "T", "L", "R"), spec.strips, strict=True)), **extra)
    raw = (HERE / f"Farm{part}.in").read_text()
    body = re.sub(r"@([A-Z]+)@", lambda m: str(data[m[1]]), raw)
    output = directory / f"{spec.module}{part}.lean"
    output.write_text(body)
    return output


def emit(directory, spec, t):
    rows, reps = values(t, spec)
    wire = t["dispatch_report"]
    require(len(wire) == 256 and all(type(i) is int and 0 <= i < 256 for i in wire), "bad bytes")
    lines = ["  | ." + f + " => " + str(reps[f]) for f in FACES]
    counts = " | ".join(f".{f} => {len(reps[f])}" for f in FACES)
    write(directory, spec, "Table", CHUNKS=chunks(rows), REPS="\n".join(lines),
          WIRE=literal(wire, 16), COUNTS=counts)
    kept = [i for i, n in enumerate(t["labels_by_root"]) if n]
    witnesses = {(rows[i] >> 29) % 128: (j, k) for j, f in enumerate(FACES)
                 for k, i in enumerate(reps[f])}
    seats = [witnesses[n] for n in range(1, spec.labels+1)]
    write(directory, spec, "Packet", ROOTS=literal(kept, 14), WITNESSES=literal(seats, 8))
    write(directory, spec, "Decode")
    write(directory, spec, "Letter")
    print(f"{spec.name} · both captures agree · 256-byte SHA-256 {spec.digest}", flush=True)
