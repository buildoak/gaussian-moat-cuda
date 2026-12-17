# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""CPU checks of the run contracts for both weighted scans. No CUDA required."""
from copy import deepcopy
import hashlib
from math import isqrt
from pathlib import Path
import sys
from types import SimpleNamespace
import unittest

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "postflight"))
import paper_reentry as paper  # noqa: E402


def disk_grid(k, r):
    """Each nonzero column starts at its lower shared diagonal corner."""
    from math import isqrt
    from itertools import accumulate
    upper = isqrt(r*r//2)//256
    low = [max(0,i-1) for i in range(upper+1)]
    high = [isqrt(r*r - (i*256)**2)//256 for i in range(upper+1)]
    offset = list(accumulate((h-l+1 for l,h in zip(low, high)), initial=0))
    size = offset[-1]
    raw = (f'grid_hash_schema=tower_table_v1;R_inner=101;R_outer={r};R_inner_sq=10201;R_outer_sq={r*r}'
           f';K={k};S=256;C=5;offset=0,0;i_min=0;i_max={upper};tile_count={size}')
    for name, values in [('j_low',low), ('j_high',high), ('tower_offset',offset)]:
        raw += ';' + name + '=' + ','.join(map(str, values))
    return size, upper+1, hashlib.sha256(raw.encode("ascii")).hexdigest()


class DiskTests(unittest.TestCase):
    def test_grid32(self):
        self.assertEqual(disk_grid(32, 2823061), (47772405, 7798, paper.REPLAY32_GRID))

    def test_collar(self):
        k, r, R = 34, 101, 24289458
        # Outer threshold at a given radius, and the first radius too
        # far out for a walk whose largest squared distance is N.
        n = 3587889**2 + 24023000**2
        self.assertEqual(n, 589977476476321)
        self.assertEqual(R, 1+isqrt(n+k+isqrt(4*k*n)))
        inner = r*r + k + isqrt(4*k*r*r)
        outer = R*R + k - isqrt(4*k*R*R)
        self.assertEqual((inner, outer-n), (11412, 10196155))
        self.assertEqual((28**2 + 103**2, inner), (11393, 11412))
        bz = paper.expected_bz(dict(k_sq=k, r_inner=r, r_outer=R))
        self.assertEqual(bz["bz_i_candidates"], [inner])
        self.assertEqual(bz["bz_o_candidates"], [outer])
        for wrong in ((34, 101, R-1), (34, 100, R), (32, 101, R), (34, 101, 2823061)):
            with self.assertRaises(paper.base.ReentryError):
                paper.expected_bz(dict(zip(("k_sq", "r_inner", "r_outer"), wrong)))

    def test_census_contract(self):
        size, columns, grid = disk_grid(34, 24289458)
        self.assertEqual((size, columns), (3535361206, 67091))
        row = dict(k_sq=34, r_inner=101, r_outer=24289458, expected="MOAT", sample_seed=34)
        cmd = ["campaign_main_cuda", "--source34", paper.EXACT]
        folder = Path("simulation")
        paths = dict(sample_manifest_path=str(folder / "samples.manifest.json"),
                     tile_sample_path=str(folder / "samples.tiles.jsonl"), span_cert_path="")
        sha = "a"*40
        archs = (("NVIDIA GeForce RTX 4090", "sm_89"), ("NVIDIA GeForce RTX 5090", "sm_120"))
        for gpu, arch in archs:
            args = SimpleNamespace(expected_gpu=gpu, source_sha=sha, bundle="source34")
            profile = dict(
                radii=paper.geometry(row), region="full-octant", command=cmd, verdict=row["expected"],
                telemetry_level="audit", early_exit_enabled=False, early_exit_taken=False,
                artifacts=paths, bz=paper.expected_bz(row),
                tiles=dict(active=size, produced=size, ingested=size, columns_ingested=columns),
                timings_seconds=dict(total=40000.0), device=dict(name=gpu),
                build=dict(identity=f"campaign_main_cuda:{sha}:{arch}", cuda_arch=arch, commit=sha),
                hashes=dict(grid=grid, grid_hash=grid, grid_hash_schema="tower_table_v1"),
                stats_v2=dict(**paths, telemetry_level="audit", sample_seed=34, geo_i_tiles=1,
                              sample_target_count=512, tile_samples_written=512),
                host_tileop_counters=dict(emitted_overflow_bit_count=0),
                overflow_counters=dict(k1_cand_overflow_count=0, k4_prime_overflow_count=0,
                                       k4_group_overflow_count=0, k5_port_overflow_count=0))
            def validate(doc):
                return paper.validate_profile(doc, row, cmd, args, folder)
            self.assertEqual(validate(profile), "MOAT")
            for field, key, bad in (("hashes", "grid", paper.REPLAY32_GRID),
                                    ("tiles", "active", 47772405),
                                    ("tiles", "ingested", size-1),
                                    ("tiles", "columns_ingested", columns-1),
                                    ("overflow_counters", "k4_group_overflow_count", 1),
                                    ("stats_v2", "geo_i_tiles", 0),
                                    ("stats_v2", "tile_samples_written", 511),
                                    ("timings_seconds", "total", 0),
                                    ("timings_seconds", "total", float("nan")),
                                    ("build", "cuda_arch", "sm_90"),
                                    ("bz", "bz_o_candidates", [])):
                edited = deepcopy(profile)
                edited[field][key] = bad
                with self.subTest(device=gpu, key=key, value=bad):
                    with self.assertRaises(paper.base.ReentryError):
                        validate(edited)
        with self.assertRaises(paper.base.ReentryError):
            paper.census_architecture(32, archs[1][0])


if __name__ == "__main__":
    unittest.main()
