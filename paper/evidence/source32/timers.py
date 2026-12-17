"""Which part of one actual K=32 scan did we spend finding primes?"""
from __future__ import annotations

import json
import math
from pathlib import Path

HERE = Path(__file__).resolve().parent
GEOMETRY = dict(k_sq=32, r_inner=101, r_outer=2_823_061, width=2_822_960)
NAMES = ["replay32-" + s for s in ("warmup", "run1", "run2", "run3")]


def require(ok, what):
    if not ok:
        raise ValueError(what)


def intervals(rows, revision):
    require([r["id"] for r in rows] == NAMES, "scan order")
    table = []
    for r in rows:
        p = r["measurement"]
        require(p["build"]["commit"] == revision and p["radii"] == GEOMETRY, "build or geometry")
        require(p["tiles"]["ingested"] == 47_772_405 and p["verdict"] == "MOAT"
                and p["early_exit_taken"] is False, "incomplete disk")
        stage = p["cuda_stage_timings_seconds"]
        wall = p["timings_seconds"]
        # These events are disjoint in the compute stream. Transfers use other streams.
        times = (stage["k1_sieve"], stage["mr"], stage["compact"], stage["uf"],
                 stage["face_encode"], stage["face_sort_pack"])
        require(all(math.isfinite(x) and x > 0 for x in times), "device event")
        require(sum(times) <= wall["cuda_k1_k5"] <= wall["total"] <= r["external_wall_seconds"],
                "clock order")
        table.append((wall["total"], r["id"], times))
    runs = sorted(table[1:])
    require(runs[0][0] < runs[1][0] < runs[2][0], "ambiguous middle time")
    return runs


def main():
    ordinary = json.loads((HERE.parent / "release/measurements/records.json").read_bytes())
    census = json.loads((HERE / "measurements/records.json").read_bytes())
    a, b = ordinary["replay32"]["rows"], [row for row in census if row["id"] in NAMES]
    require([r["seed_decimal"] for r in a] == [r["seed_decimal"] for r in b], "sample seeds")
    for label, rows, revision in [
        ("Crossing", a, "32a1c4f9b09a51d51e10989d65a7d2dde80d28ef"),
        ("Crossing and count", b, "b44a78984a5035bac3587dbc26d32e0bb7a47005"),
    ]:
        print(label)
        for i, (seconds, name, times) in enumerate(intervals(rows, revision)):
            k1, mr, compact, uf, encode, pack = times
            print(f"  {name}  engine {seconds:.3f}  sieve {k1:.3f}  MR {mr:.3f}"
                  f"  together {k1 + mr:.3f} ({(k1 + mr) * 100 / seconds:.2f}%)"
                  f"  compact {compact:.3f}  UF {uf:.3f}  sides {encode + pack:.3f}"
                  + ("  *" if i == 1 else ""))
    print("Seconds. * marks the middle engine time. Device intervals divided by engine time")
    print("describe those runs. They do not predict what a different sieve would cost.")


if __name__ == "__main__":
    main()
