"""Reconstruct the octant grid directly from integer sections (paper, Lemma 2 in §4.4).

This code does not call the application's corner tests or its endpoint trimmer.
The serialized hash formats are those of src/snapshot.cpp and campaign_constants.cpp.
"""
from array import array
from hashlib import sha256
from math import isqrt


def towers(inner, outer, side=256):
    """Yield inclusive (first row, last row) pairs in column order."""
    if not 0 < inner < outer or outer - inner <= 1 or side < 1:
        raise ValueError("expected positive radii, width > 1 and positive tile side")
    a, b = inner * inner, outer * outer
    x_last = isqrt(b // 2)
    turn = isqrt((a - 1) // 2) + 1  # first integer x with 2 x² >= a
    for left in range(0, x_last + 1, side):
        right = min(left + side, x_last)
        # Lower envelope decreases to the diagonal and then increases.
        # If turn is available it achieves the smallest possible integer height.
        if right < turn:
            bottom = isqrt(a - right * right - 1) + 1
        else:
            bottom = max(left, turn)
        top = isqrt(b - left * left)
        # Closed squares. If bottom is a grid multiple, keep the row below it.
        yield max(0, (bottom - 1) // side), top // side


def constants_hash(k, inner, outer):
    text = f"K={k};R_inner={inner};R_outer={outer};offset=0,0;collar={isqrt(k)}"
    return sha256(text.encode()).hexdigest()


def _numbers(digest, values):
    for i in range(0, len(values), 8192):
        if i:
            digest.update(b",")
        digest.update(",".join(map(str, values[i:i + 8192])).encode())


def reconstruct(k, inner, outer, legacy=False):
    """Regenerate counts and grid fingerprints with bounded memory."""
    low, high, offsets = array("I"), array("I"), array("Q", [0])
    for lo, hi in towers(inner, outer):
        if hi < lo or (low and (max(lo, low[-1]) > min(hi, high[-1])
                                or abs(lo - low[-1]) > 1 or abs(hi - high[-1]) > 1)):
            raise ValueError("invalid tower or broken overlap invariant")
        low.append(lo)
        high.append(hi)
        offsets.append(offsets[-1] + hi - lo + 1)
    prefix = f"R_inner={inner};R_outer={outer}"
    geometry = f";K={k};S=256;C={isqrt(k)};offset=0,0"
    count = f";tile_count={offsets[-1]}"
    digest = sha256((f"grid_hash_schema=tower_table_v1;{prefix}"
                     f";R_inner_sq={inner**2};R_outer_sq={outer**2}{geometry}"
                     f";i_min=0;i_max={len(low) - 1}{count}").encode())
    for field, values in [("j_low", low), ("j_high", high), ("tower_offset", offsets)]:
        digest.update(f";{field}=".encode())
        _numbers(digest, values)
    hashes = {"tower_table_v1": digest.hexdigest()}
    if legacy:
        # The original schema writes each (i,j), even for billion-tile jobs.
        # Stream the same bytes a column at a time instead of sorting a giant list.
        digest = sha256(f"{prefix}{geometry}{count};tiles=".encode())
        for i, (lo, hi) in enumerate(zip(low, high)):
            if i:
                digest.update(b"|")
            first = str(i) + ","
            digest.update("|".join(first + str(j) for j in range(lo, hi + 1)).encode())
        hashes["coordinate_list"] = digest.hexdigest()
    return offsets, hashes
