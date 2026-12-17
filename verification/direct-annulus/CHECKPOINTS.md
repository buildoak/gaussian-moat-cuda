# Direct-coordinate checker for K = 36 and K = 40

Run each command in a fresh working directory with the source archive extracted. Use a C++17 compiler with unsigned 128-bit integers, POSIX file APIs and pthreads. The build binds receipts to the exact concatenation of `direct.cpp`, `seam.hpp` and `sha256.hpp`. Check the archive's own hash before extracting. The source digest must agree across all hosts. Thread count, slab width and per-lane batching can differ.

```sh
sha256sum -c chunks.sha256
sh build.sh 40
sh test.sh 40
python3 test_seams.py --k 40 --large --jobs 3
```

On macOS use `shasum -a 256 -c chunks.sha256`. The Python test needs only the standard library. On a Mac using uv run `uv run --offline test_seams.py --k 40 --large --jobs 3`. A K36 build uses `sh build.sh 36` and `sh test.sh 36`.

## Compute chunks

The 855,000,001 to 855,262,145 shell has 604,761,663 columns. Chunk j out of 64 covers the half-open interval from `floor(j*604761663/64)` to `floor((j+1)*604761663/64)`. The first chunk is 0. Each file needs a fresh output path. The collecting host must require successful exits and match each file to its expected range.

```sh
j=0
key=$(printf '%03d' "$j")
./direct40 --inner 855000001 --outer 855262145 --cutoff 4096 \
  --jobs 32 --slab 64 --progress 8192 --chunks 64 --chunk "$j" \
  --save "$key.seam" > "$key.json" 2> "$key.log"
```

If a host stops, a completed chunk can be reused. A partial chunk must be recomputed under a new name. Transfer the complete .seam, JSON, log and a digest manifest for each successful run. A chunk reports `SLICE_ONLY` unless it covers the whole graph.

## Merge in increasing x order

```sh
set --
for j in $(seq 0 63); do
  set -- "$@" --merge "$(printf '%03d.seam' "$j")"
done
./direct40 --inner 855000001 --outer 855262145 --cutoff 4096 "$@" > full.json 2> full.log
```

Only a successful exit and a `FULL` result cover the complete graph. A partial merge is allowed with explicit `--x-begin` and `--x-end` bounds. Add `--save` with a fresh destination to produce a larger receipt. The independent high-radius test interval `[400000000,400000256)` has JSON SHA-256 `82cd8b27adf86f7f513bca090ae193c4bb54768529019bd098586d28d5ea77cd`.

## What the seal verifies

Every receipt includes four kinds of information.

* The source identity, K, radii, divisor cutoff and x range.
* The partial graph statistics, including the maximum norm and tie-broken coordinate of any site connected to the inner collar. This includes components touching neither interface.
* All retained sites in the first and last six columns, labelled by component. Each label carries its inner mark and the farthest coordinate of the entire component.
* A SHA-256 trailer over the preceding bytes. The checksum detects corruption and provides no authentication of the execution.

The merger requires ordered, contiguous and disjoint intervals. It checks the source, parameters and digest. It recounts lattice sites with a difference of disks, regenerates every site on both cuts, rechecks all edges forced by those sites, verifies the reported extrema as candidate sites and recomputes all cross-cut edges. The true interior equivalences and aggregate counts still depend on the chunk computation. A hostile operator could generate a fresh digest for invented interior results. An independent full rerun is needed to verify those results.

The graph contains all Gaussian primes in the closed octant shell and may contain extra composite sites. A full result of `NO_CROSSING_IN_SUPERGRAPH` excludes a crossing in the Gaussian-prime subgraph conditional on correct execution. A crossing in this enlarged graph is inconclusive for the true graph. These are static-annulus questions. The tool does not test reachability from the origin.
