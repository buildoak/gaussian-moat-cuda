"""Compare the recorded path and curve endpoints without reading the certificates."""

import json
from pathlib import Path

from compare import CLAIMS, DOI, check_links, norm, require


def audit(paths, curves):
    require(paths["doi"] == DOI, "unexpected deposit")
    require([p["k"] for p in paths["paths"]] == list(CLAIMS), "path coverage")
    require([c["K"] for c in curves] == list(CLAIMS), "curve coverage")
    for path, curve in zip(paths["paths"], curves, strict=True):
        k = path["k"]
        target, count, digest = CLAIMS[k]
        require(path["target"] == curve["P"] == target, f"K={k} endpoint")
        require(path["target_norm"] == curve["norm"] == norm(target), f"K={k} norm")
        require(path["points"] == count, f"K={k} point count")
        pieces = path["pieces"]
        require(len(pieces) == (62 if k == 40 else 1), f"K={k} piece count")
        links = []
        for i, part in enumerate(pieces):
            require(part["index"] == i and part["points"] > 0, f"K={k} piece {i}")
            links.append((part["start"], part["target"], part["points"], part["canonical_sha256"]))
        check_links(links, target, count)
        require(max(p["max_norm"] for p in pieces) == norm(target), f"K={k} maximum norm")
        largest = max(p["max_step_sq"] for p in pieces)
        require(0 < largest == path["max_step_sq"] <= k, f"K={k} largest squared jump")
        # At K=40 the deposit gives a digest of the manifest, not the joined list.
        if k != 40:
            require(path["joined_sha256"] == links[0][3] == digest, f"K={k} path digest")


if __name__ == "__main__":
    here = Path(__file__).resolve().parent
    audit(
        json.loads((here / "receipts.json").read_bytes()),
        json.loads((here.parent / "compare-curves" / "receipt.json").read_bytes()),
    )
    print("All six recorded endpoints and norms agree. No certificate replayed.")
