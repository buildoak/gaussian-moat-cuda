"""Check the split annulus record in §7.3. No GPU or external files needed."""
from hashlib import sha256
from pathlib import Path
import json

def check(raw):
    run = json.loads(raw)
    expected = dict(
        schema="cuda_static_reach_equivalence_v1", proof_status="DIAGNOSTIC_NON_CLAIM",
        status="CUDA_STATIC_REACH_EQUIVALENCE_PASS", k_sq=36, r_start=60_000_000,
        r_final=60_008_192, microband_width=4096, segments=2, interior_inner_seed_ports=0,
        interior_outer_seed_ports=0, full_tiles=6_125_167, full_static_tiles=6_125_167,
        stitched_tiles=6_359_560, full_static_enabled=True, comparator_enabled=True,
        enable_full_static_handoff=True, full_spanning=True, full_static_spanning=True,
        stitched_spanning=True, verdict_equal=True, equivalent=True, handoff_equal=True,
        full_static_rejected=False, stitched_rejected=False, retirement_reobserve_violations=0,
        retirement_pending_edge_violations=0,
    )
    for key, value in expected.items():
        if type(run[key]) != type(value) or run[key] != value:
            raise ValueError(f"check {key}")
    if run["r_final"] - run["r_start"] != run["segments"] * run["microband_width"]:
        raise ValueError("the widths do not add up")
    if run["seed_policy"] != dict(full="kOneBand", stitched_first="kFirstBand",
                                 stitched_interior="kInteriorBand", stitched_final="kFinalBand"):
        raise ValueError("which bands seed the walk?")
    if len(run["overflow_counters"]) != 12 or any(run["overflow_counters"].values()):
        raise ValueError("overflow counters")
    digest = 'f5b479363b19b76ff1e0dd8f7b7b9f3766cafe6a9d533d7e86e74ff12ba7c721'
    if not run["full_static_handoff_sha256"] == run["final_handoff_sha256"] == digest:
        raise ValueError("different records on the outer boundary")
    if sha256(raw).hexdigest() != '53f77c6df6f02d12a12a68e0a6ccafcfc381eafc7e828619b6ff3b7358fc0dae':
        raise ValueError("the saved record has changed")
    return run

if __name__ == "__main__":
    r = check(Path(__file__).with_name("split.json").read_bytes())
    print(f'PASS one annulus ({r["full_tiles"]:,} tiles) and two bands ({r["stitched_tiles"]:,}).')
    print("Both recorded a crossing and the same final digest. The starts were supplied.")
