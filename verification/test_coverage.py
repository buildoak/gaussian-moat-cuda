# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""One sampled tile can cover several strata, without taking two sample slots."""
from copy import deepcopy
import json
from pathlib import Path
import subprocess
import sys
import tempfile

FIX = Path(__file__).resolve().parent / "fixtures" / "tile_samples"


def main(executable):
    # The fixture uses a genuine inner-flagged tile at (0,0). Invent a
    # small population for testing the consistency checks on metadata.
    data = json.loads((FIX/"valid-manifest.json").read_text())
    pop = dict(geo_I=1, geo_O=2, axis=1, diagonal=1, high_pressure=3, deterministic_random=4)
    hits = {k: int(k != "geo_O") for k in pop}
    data["sample_plan"] = dict(population_counts=pop, covered_counts=hits)
    data["population_exhaustion"] = {
        name: dict(population=n, population_exhausted=hits[name] == n) for name, n in pop.items()
    }
    for item in data["selection"]:
        name = item["class"]
        item["population_exhausted"] = hits[name] == pop[name]
        if name in ("axis", "diagonal"):
            item["target_count"] = 1

    with tempfile.TemporaryDirectory() as folder:
        path = Path(folder)/"test.json"

        def check(doc, reason=""):
            path.write_text(json.dumps(doc))
            test = subprocess.run([executable, "--manifest", path, "--samples", FIX/"valid.tiles.jsonl"],
                                  capture_output=True, text=True)
            if test.returncode != int(bool(reason)) or reason not in test.stderr:
                raise ValueError((reason, test.returncode, test.stdout, test.stderr))

        check(data)
        for key in hits:
            bad = deepcopy(data)
            bad["sample_plan"]["covered_counts"][key] ^= 1
            check(bad, "sample coverage mismatch")
        bad = deepcopy(data)
        bad["population_exhaustion"]["axis"]["population"] = 2
        check(bad, "sample population mismatch")
        bad["sample_plan"]["population_counts"]["axis"] = 2
        check(bad, "sample coverage mismatch")
        bad["population_exhaustion"]["axis"]["population_exhausted"] = False
        check(bad, "sample exhaustion flags disagree")
        for item in bad["selection"]:
            if item["class"] == "axis":
                item["population_exhausted"] = False
        check(bad, "below quota")
    print("One shared sample, ten inconsistent declarations rejected.")


if __name__ == "__main__":
    main(sys.argv[1])
