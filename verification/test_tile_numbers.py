# /// script
# requires-python = ">=3.9"
# dependencies = []
# ///
"""Check the integer and geometry boundaries of tile_sample_check."""

import argparse
from copy import deepcopy
import json
from math import isqrt
from pathlib import Path
import subprocess
import tempfile


FIXTURES = Path(__file__).resolve().parent / "fixtures" / "tile_samples"
MAX_RADIUS = 2**32 - 1


def empty_report():
    return dict(n=[0] * 4, face_groups=[0] * 192, inner_flags=[0] * 16, outer_flags=[0] * 16, tile_flags=2)


def check(binary, sample, manifest=None, error=None):
    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(tmp)
        data = folder / "tile.jsonl"
        data.write_text(json.dumps(sample) + "\n")
        command = [binary, "--samples", data]
        if manifest is not None:
            spec = folder / "manifest.json"
            spec.write_text(json.dumps(manifest))
            command.extend(["--manifest", spec])
        run = subprocess.run(command, text=True, capture_output=True, timeout=30)
    if error is None:
        expected = "tile sample check PASS: checked=1" + (" manifest=checked" if manifest else "")
        if run.returncode or run.stdout.strip() != expected:
            raise AssertionError(f"valid record failed\n{run.stdout}{run.stderr}")
    elif run.returncode != 1 or error not in run.stderr:
        raise AssertionError(f"expected rejection for {error!r}\n{run.stdout}{run.stderr}")


def boundary_cases(binary, original):
    # A group may be renamed consistently, including to the last label.
    # The selection score may be fractional, unlike the two counts.
    renamed = deepcopy(original)
    renamed["tileop"]["face_groups"][:3] = [128] * 3
    renamed["tileop"]["inner_flags"] = [0] * 15 + [128]
    renamed["pressure"] = dict(score=0.5, port_count=3, group_count=1)
    check(binary, renamed)

    # The only Gaussian prime at radii 1 through 2 is (1,1).
    sample = dict(original, k_sq=1, r_inner=1, r_outer=2, width=1, tileop=empty_report())
    op = sample["tileop"]
    op.update(tile_flags=0, n=[1, 0, 1, 0])
    op["face_groups"][:2] = [1, 1]
    op["inner_flags"][0] = op["outer_flags"][0] = 1
    check(binary, sample)

    # The first tile fits wholly inside radius 500. A distant outer collar
    # cannot change its report, even when a squared difference exceeds INT128_MAX.
    far = dict(original, r_outer=MAX_RADIUS, width=MAX_RADIUS - original["r_inner"])
    check(binary, far)
    marked = deepcopy(far)
    marked["tileop"]["outer_flags"][0] = 1
    check(binary, marked, error="semantic label")
    # Raising R by one used to wrap R^2 to zero and validate an empty tile.
    invalid = dict(far, r_outer=2**32, width=far["width"] + 1, tileop=empty_report())
    check(binary, invalid, error="squared radius")

    # At the last admissible radius, the halo can protrude beyond uint64
    # norms. Only six sites of this halo survive clipping. All are composite.
    i, j = 11859207, 11867358
    x, y = i * 256, j * 256
    R = MAX_RADIUS
    if not (R - 400) ** 2 <= x * x + y * y <= R * R:
        raise AssertionError("the lower corner must activate the square")
    norms = [
        a * a + b * b
        for a in range(x - 1, x + 258)
        for b in range(y - 1, min(y + 257, isqrt(R * R - a * a)) + 1)
    ]
    if len(norms) != 6 or any(all(n % p for p in (2, 5, 13)) for n in norms):
        raise AssertionError("expected six composite norms")
    tile = dict(i=i, j=j, a_lo=x, b_lo=y)
    check(binary, dict(far, k_sq=1, r_inner=R - 400, width=400, tile=tile,
                       tileop=empty_report(), sample_class="deterministic_random"))


def main(binary):
    original = json.loads((FIXTURES / "valid.tiles.jsonl").read_bytes())
    manifest = json.loads((FIXTURES / "valid-manifest.json").read_bytes())
    check(binary, original, manifest)
    boundary_cases(binary, original)
    for field, value, reason in [
        ("schema_version", 2**32 + 1, "schema_version"),
        ("k_sq", 36.5, "k_sq"),
        ("k_sq", 0, "k_sq"),
        ("k_sq", 2**32 + 36, "k_sq"),
        ("k_sq", 128**2, "collar"),
        ("r_inner", 0, "r_inner"),
        ("r_outer", 500.5, "r_outer"),
        ("width", 400.25, "width"),
    ]:
        check(binary, dict(original, **{field: value}), error=reason)
    for field, value in [("i", 2**32), ("j", -2**32), ("a_lo", 0.5), ("b_lo", 2**63)]:
        sample = deepcopy(original)
        sample["tile"][field] = value
        check(binary, sample, error="tile." + field)
    for field, value in [("n", 256), ("face_groups", -255), ("inner_flags", True), ("outer_flags", 0.5)]:
        sample = deepcopy(original)
        sample["tileop"][field][0] = value
        check(binary, sample, error=field)
        sample["tileop"][field] = original["tileop"][field] + [0]
        check(binary, sample, error="exactly")
    for field, value, reason in [
        ("tile_flags", 256, "tile_flags"),
        ("n", [50] * 4, "capacity"),
        ("face_groups", [1, 1, 1, 1] + [0] * 188, "padding"),
        ("face_groups", [129, 1, 1] + [0] * 189, "label"),
    ]:
        op = dict(original["tileop"], **{field: value})
        check(binary, dict(original, tileop=op), error=reason)
    # At K=1 even independent regeneration overflows on this tile. Two
    # identical overflow sentinels cannot stand in for two valid reports.
    overflow = dict(empty_report(), tile_flags=1)
    check(binary, dict(original, k_sq=1, tileop=overflow), error="overflow")
    for field, value in [("port_count", 3.5), ("group_count", -1), ("score", True)]:
        check(binary, dict(original, pressure={field: value}), error=field)

    for field, value in [
        ("sample_count", 1.5),
        ("target_tile_samples", True),
        ("target_tile_samples", 0),
        ("target_seam_samples", 0.5),
        ("seed", -1),
    ]:
        check(binary, original, dict(manifest, **{field: value}), error=field)
    spec = dict(manifest, population_exhaustion={"geo_I": {"population": 0.5}})
    check(binary, original, spec, "population")
    spec = deepcopy(manifest)
    spec["class_counts"]["geo_I"] = 1.5
    check(binary, original, spec, "class_counts")
    spec = deepcopy(manifest)
    spec["selection"][0]["target_count"] = 1.5
    check(binary, original, spec, "target_count")


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("tile_sample_check", type=Path)
    main(cli.parse_args().tile_sample_check.resolve())
