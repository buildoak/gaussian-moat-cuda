# Could you have jumped there?

[Development history](../README.md) · [Recovered checks](checks/) · [The proof](../../paper/editions/04-correctness.md)

Stand on the Gaussian prime (322, 953). The circle of radius 1,000 is less than six units away. Can you jump inside it in one step of at most six units? You can land on **any lattice point**.

From the repository root, with Node.js 20 or later, try

```sh
node legacy/archaeology/checks/check-boundary-counterexample.mjs
```

The best move is (−3, −5). You land at (319, 948), whose squared distance from zero is 1,000,465. Even that is too far. The program tries 113 displacements, including staying put. It also tests the narrow intervals of squared radii that the boundary check examines for the ring from 1,000 to 2,000. Neither interval contains a Gaussian prime norm.

This was a counterexample to an old explanation of the boundary check. The radial collar can include more primes than a walk could reach in a single jump from inside the circle. A walk that **does** enter from inside still has to land in the collar. That direction suffices for the upper bound. See [Appendix E.2](../../paper/editions/appendix-e-proof-details.md).

Another question concerned the very last columns near the diagonal. Could we infer the length of a continuous slice of a ring from the number of squares it touched? The [revised argument](../../methodology/tile-operator-definition-v-claude.md) counts the integer points in each vertical section directly. The [cover check](checks/check-cover-independent.mjs) takes the opposite route on small rings. It lists every lattice point, then every square that contains it.

The [other recovered experiments](checks/) include a test of every subset of sixteen points at a tile corner and a way to find the two neighbouring squares in [the illustration of ports five, six and seven](../../paper/evidence/bridge/). The JavaScript checks run from a source snapshot.

## Where the earlier prototypes went

Two programs compare CUDA with C++. How many bytes do they expect in a report?

For this part, use a full Git checkout with the [historical revisions](../revisions.tsv). The [resolver](../resolve.py) translates the original research identifier into the corresponding revision here.

```sh
rev=$(python3 -B legacy/resolve.py 1d7e84f) &&
git grep 'TILEOP_SIZE = ' "$rev" -- \
  tiles-maxxing/tile-compare/compare.py \
  tiles-maxxing/campaign-sqrt-36/tile-cpp/tests/compare_tileops.py
```

Look for 128 in `tile-compare` and 256 in `campaign-sqrt-36`. They belong to different formats. The former allows a consistent renaming of groups. Read [how the extra bit fitted](../packing.md) before interpreting a comparison.

All the paths below coexist at that **one revision**, just before the May reorganisation. To inspect a file, substitute its path in this example.

```sh
rev=$(python3 -B legacy/resolve.py 1d7e84f) &&
git show "$rev:methodology/tile-tales/compositor.py" | grep -E 'diagonal_pairs|def _merge_overlap'
```

The old Python experiment compared a bottom-to-top walk in a rectangular lattice with a tiled calculation. It could join copies of a point even across **diagonal** neighbours by looking inside both tiles. The [later argument](../../paper/editions/04-correctness.md) has to explain how the copies communicate through side neighbours using only reports.

| At `1d7e84f` | What to read |
|---|---|
| `legacy/_archive/solver/src/`, `legacy/_archive/legacy-cuda/` | Rust band stitching and early CUDA prime generation. Start with `stitcher.rs` and `sieve_kernel.cu`. |
| `legacy/_archive/prototype/`, `legacy/_archive/lb-probe/src/` | Python strip composition in `compose.py` and the Rust shell experiment in `probe.rs`. |
| `legacy/tile-probe/crates/`, `legacy/src/`, `legacy/tools/` | Scan lines, independent strips, fat stripes and the device merge. Compare `moat-kernel/src/scanline.rs`, `gpu_uf.cu` and `curvature-calc.py` with [the failure analysis](../gpu.md). |
| `legacy/tiles-maxxing-archive/tile-cuda/` | The single-kernel experiment in `src/tile_kernel.cu` and the two sieve capacity probes under `tools/`. |
| `methodology/tile-tales/`, `methodology/lemmas/`, `methodology/lemmas_v2/` | Direct and tiled connectivity, the arc-following columns in `grid-composition.md` and the later campaign blueprint. |
| `tiles-maxxing/tile-validator/`, `tiles-maxxing/tile-compare/` | Recover face positions with `validate.py` and compare group partitions with `compare.py`. |
| `tiles-maxxing/campaign-sqrt-36/` | CPU tile, separate compositor and multi-kernel GPU implementation. Compare the [old √40 tree](../campaign-sqrt-40/). |
| `tiles-maxxing/cuda-campaign-v2-sqrt-40/` | A second √40 implementation with focused tests for ordering collisions, dense labels and geometry. Follow [the grid change](../alignment.md). |
| `tools/coverage/`, `tools/sizing/` | `coverage_verifier.py` asks which squares are present. `tileop_sizing_study.py` samples how much space their contacts require. |

**Scope of the lookup.** Against the saved prototype directories, this revision matched 213 of 214 selected source files byte for byte. The sole difference was the local output directory in `campaign-sqrt-36/tile-cpp/tests/census_tiles.cpp`. All 18 selected build files and 27 of 29 design notes matched exactly. Only local paths changed in the other two notes. The comparison covered source, tests and supporting files, excluding generated builds, runs, deployment material, external inputs and witness tables. It establishes file identity only. Use [the evidence guide](../../paper/evidence/) to identify what actually ran.
