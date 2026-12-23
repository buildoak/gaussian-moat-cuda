# Can we fold up a rectangle?

[History](README.md) · March 2026

Give each of two farmers a map. They share a strip of land. There are ten possible places to pass the impala from the first farmer to the second. Pick the best of the ten. Have we found the smallest jump allowance for the journey?

## Pass the pencil back

Start at (8599, 8656) and finish at (8608, 8667). [The two sheets](../paper/evidence/handover/) contain 23 primes between them. The best single meeting requires a jump of four. With three changes of sheet, √10 suffices.

![The impala changes sheets three times on a path through the overlapping maps.](../paper/figures/handover.svg)

With Node.js 20 or newer, check the little example offline.

```sh
(cd paper/evidence/handover && node build.mjs --check)
```

Expect ten possible meetings, squared costs 16 or 26 with one change and 10 with three. The checker finds the best worst jump by allowing each prime in turn as an intermediate landing. This is a later test of an early idea, using the [saved example](../paper/evidence/handover/README.md).

## The first two implementations

The plane note is `research/2026-03-20-og-ideas.md` at `64efd42`. The [chronology](../reference/tileop-history.md) traces the proposal to retain boundary connections and explains the limitation of a formula that allows just one handover.

At `592dab1` the Python prototype in `prototype/tiling.py` kept coordinates and a local component number for each boundary contact. In `prototype/compose.py`, `_seam_merge` tests pairs of contacts across the seam. `compose_grid_hierarchical` folds neighbouring rectangles together horizontally and vertically, repeating until only one remains. The bigger rectangle can forget its internal seams once their connections are represented on the outside.

The Rust version appears at `0d0ac2f`. Look at the join in the recorded 20 March push.

```sh
rev=$(python3 legacy/resolve.py 64efd42) &&
git show "$rev:tile-probe/src/compose.rs" | grep -A 5 'for left_port in &left.face_right'
```

Look for nested loops, `port_distance_sq` and `uf.union`. The right component numbers get an offset to keep them distinct from the left ones. Joining **every** eligible pair and taking the resulting connected groups allows the impala to come back. That much was already there. The later [aligned grid](alignment.md) changes how neighbours identify a shared contact.

A correct join still needs all the pieces where a route might go. What if the farm ends before the detour does?

[Next · Follow the first probe out of bounds](candidate.md)
