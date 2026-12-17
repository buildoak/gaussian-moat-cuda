"""Small regressions for the receipt checks. The four dummy wires test metadata only."""
from __future__ import annotations

import json
import sys
import unittest

sys.dont_write_bytecode = True
import audit34 as a  # noqa: E402
import receipt34 as r  # noqa: E402


def tiny_fixture():
    identity = dict(k_sq=34, r_inner=101, r_outer=478, width=377, claim_id="k34-r101-w377",
                    region="full-octant", telemetry_level="audit", schema_version=2)
    basic = dict(seed=34, target_count=512, quotas=a.QUOTAS, rank_algorithm="tile-rank-v2")
    # Earlier classes have already taken both axis tiles and both diagonal tiles.
    chosen = [("geo_I", 0, 0), ("geo_O", 1, 1), ("geo_O", 0, 1), ("high_pressure", 1, 0)]
    counts = dict.fromkeys(a.QUOTAS, 0)
    lines, hot = [], []
    for kind, i, j in chosen:
        counts[kind] += 1
        op = dict(n=[1, 0, 0, 0], face_groups=[1] + [0]*191, tile_flags=0,
                  inner_flags=[int(kind == "geo_I")] + [0]*15,
                  outer_flags=[int(kind == "geo_O")] + [0]*15)
        t = a.summarize(a.audit.packet(op))
        score = t["pressure_score"]
        classes = ["group", "total_port", "max_face_port"] + [k for k in ("geo_i", "geo_o") if t[k]]
        hot.append(((i, j), dict(**t, tile_i=i, tile_j=j, tile_index=2*i+j, overflow=False,
                                 score=score, classes=classes)))
        item = dict(**identity, sample_plan=basic, sample_class=kind, tileop=op,
                    pressure=dict(score=score), tile=dict(i=i, j=j, a_lo=256*i, b_lo=256*j))
        lines.append(json.dumps(item).encode())
    dist = dict(sample_count=4, total_count=4, observed_min=1, observed_max=1, buckets=[dict(value=1, count=4)])
    stats = dict(distributions=dict(group_counts=dist, total_port_counts=dist, max_face_port_counts=dist,
                                    candidate_counts=None, gaussian_prime_counts=None),
                 geo_i_tiles=1, geo_o_tiles=2, geo_I=dict(tile_population=1, port_population=4),
                 geo_O=dict(tile_population=2, port_population=0),
                 high_pressure=[t for _, t in sorted(hot, key=a.pressure_order)])
    pop = dict(geo_I=1, geo_O=2, axis=2, diagonal=2, high_pressure=4, deterministic_random=4)
    done = {k: dict(population_exhausted=True, population=v) for k, v in pop.items()}
    plan = dict(**basic, classes=list(pop), population_counts=pop, covered_counts=pop.copy(),
                emitted_count=4, sample_class_counts=counts,
                quota_status={k: dict(**done[k], emitted=counts[k], quota=q) for k, q in a.QUOTAS.items()})
    selection = [{"class": k, "description": f"deterministic stratified {k} tile sample",
                  "target_count": q, "population_exhausted": True} for k, q in a.QUOTAS.items()]
    manifest = dict(**identity, seed=34, sample_count=4, target_tile_samples=512, sample_plan=plan,
                    class_counts=counts, population_exhaustion=done, selection=selection,
                    artifacts=dict(tile_sample_path=a.SAMPLES))
    return 478, dict(stats_v2=stats), manifest, b"\n".join(lines)


class ReceiptTests(unittest.TestCase):
    def test_partial_sampler(self):
        m = dict(sample_plan=dict(population_counts=dict(deterministic_random=705)))
        with self.assertRaisesRegex(ValueError, "sampler population versus grid"):
            a.check_samples(a.FULL, dict(stats_v2={}), m, b"")
        with self.assertRaisesRegex(ValueError, "total_count"):
            a.histogram(dict(total_count=705, sample_count=705), 3_535_361_206, 128)

    def test_coverage(self):
        args = tiny_fixture()
        self.assertEqual(a.check_samples(*args), [(0, 0), (1, 1), (0, 1), (1, 0)])
        args[2]["sample_plan"]["covered_counts"]["axis"] = 0
        with self.assertRaisesRegex(ValueError, "sample manifest"):
            a.check_samples(*args)
        del args[2]["sample_plan"]["covered_counts"]
        with self.assertRaisesRegex(ValueError, "sample manifest"):
            a.check_samples(*args)

    def test_order(self):
        ro, p, m, raw = tiny_fixture()
        lines = raw.splitlines()
        lines[1], lines[2] = lines[2], lines[1]
        with self.assertRaisesRegex(ValueError, "rank / eligibility"):
            a.check_samples(ro, p, m, b"\n".join(lines))

    def test_face_totals(self):
        ro, p, m, raw = tiny_fixture()
        p["stats_v2"]["geo_I"]["port_population"] += 1
        with self.assertRaisesRegex(ValueError, "face population"):
            a.check_samples(ro, p, m, raw)

    def test_geometry(self):
        self.assertEqual([len(a.outer_tiles(ro)) for ro in a.CONTROLS], [2, 4, 9, 33, 47])
        self.assertEqual(len(list(a.batch_ends("overlap", 11319))), 30)
        self.assertEqual(next(a.batch_ends("overlap", a.FULL)), (189762, 2))
        chunk, gpu = a.dispatch("overlap", a.FULL, "test")
        self.assertEqual((chunk["app_batches"], chunk["dispatcher_slabs"]), (20835, 223037))
        self.assertEqual((gpu["device_slab_tiles"], gpu["pinned_host_bytes"]), (16642, 245485152))

    def test_overlap_timers(self):
        host = dict(grid=0.1, snapshot=0, cuda_k1_k5=8, compositor=3, total=10)
        stages = dict.fromkeys(("compact", "d2h", "face_encode", "face_sort_pack", "h2d",
                                "k1_sieve", "mr", "overflow_summary", "uf"), 0.5)
        p = dict(timings_seconds=host, cuda_stage_timings_seconds=stages, radii=dict(r_outer=a.FULL))
        census = dict(timings_seconds=dict(device=1, reducer=3, prefix=0.1))
        a.clocks("overlap", p, census, 11)
        with self.assertRaisesRegex(ValueError, "clock bound"):
            a.clocks("serial", p, census, 11)
        census["timings_seconds"]["reducer"] = 9
        with self.assertRaisesRegex(ValueError, "clock bound"):
            a.clocks("overlap", p, census, 11)

    def test_names_and_progress(self):
        raw = r.checksum_list(dict.fromkeys(r.INPUTS, "a"*64), r.INPUTS)
        r.read_hashes(raw, r.INPUTS)
        for bad in (raw+raw, raw.replace(b"measure.sh", b"other/measure.sh")):
            with self.assertRaises(ValueError):
                r.read_hashes(bad, r.INPUTS)
        with self.assertRaisesRegex(ValueError, "progress count"):
            r.progress("overlap", a.FULL, [1000])


if __name__ == "__main__":
    unittest.main()
