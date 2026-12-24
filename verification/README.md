# How far can the impala get?

John Tinsman gives us a [walk from $1+i$ to a prime $P$](compare-paths/README.md) and a [curve around them both](compare-curves/README.md). Follow the walk to see how far we can get. Check the curve to see whether we could go farther.

Here $K$ is the **squared** jump limit. At $K=40$ the longest allowed jump has length $\sqrt{40}$. The two records name the same point, $(825296609,125815370)$. Its norm, the square of its distance from zero, is $696944000155135781$.

## Check Tinsman’s certificates

Run the examples on this page from the repository root on macOS or Linux. Start with Python 3.10 or later, its standard library and assertions enabled. These three commands need only the checkout.

```sh
python3 -B verification/compare-paths/check_receipts.py
python3 -B verification/compare-curves/check.py --receipt-only
python3 -B verification/compare-curves/pairs.py
```

Look for six matching endpoints and norms, six matching upper records and eight candidate jumps blocked by divisors. These are checks of **saved results**. To read the certificates independently of either search program, choose a route below. Each starts with a small test and a replay at $K=20$.

| Route | Extra requirements for replay | What a successful replay establishes |
|---|---|---|
| [Walks · lower bound](compare-paths/README.md) | C++17, the index and the selected path ZIP | Every jump from $1+i$ to $P$ is legal and every landing is prime. |
| [Enclosing curves · upper bound](compare-curves/README.md) | C++17, pthreads, pkg-config, libzstd, OpenSSL libcrypto and the selected curve ZIP | No permitted prime jump escapes. No prime inside lies farther from zero than $P$. |

Both need a 64-bit system and a compiler with unsigned 128-bit integers. Neither uses CUDA, the campaign code or its witness table. Combine the two results only for the **same deposit, $K$, endpoint and norm**. The walk gives a route to $P$ even if it visits a prime more than once. The curve bounds every route from $1+i$ even if it never visits $P$.

### Original inputs

John Tinsman, [*Gaussian Prime Moat Certificates, K20–K40*](https://doi.org/10.5281/zenodo.24600452), Zenodo, 27 November 2026, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). We transcribed the expected fields and recorded the results of our own checks. Download the required files from **that record**, keep their names and leave the ZIPs closed. The [five SHA-256 digests](tinsman-24600452.sha256) match the checks built into [compare.py](compare-paths/compare.py) and [check.py](compare-curves/check.py). A different release needs its own input list and expected results.

| File | Bytes | Needed for |
|---|---:|---|
| `CONTENTS_SHA256.txt` | 26,757 | Any walk |
| `path_compact_r20-r36.zip` | 31,528,975 | Walks at 20, 26, 32, 34, 36 |
| `path_compact_r40.zip` | 388,253,547 | Walk at 40 |
| `moat_curve_r20-r36.zip` | 64,249,197 | Curves at 20, 26, 32, 34, 36 |
| `moat_curve_r40.zip` | 1,546,652,427 | Curve at 40 |

For one case each driver checks just the files it needs. If you have all five, set `data` to their directory and check them together. Expect five lines ending in `OK`. On Linux you can use `sha256sum -c "$manifest"` in place of `shasum -a 256 -c "$manifest"`.

```sh
data="$HOME/Downloads/zenodo-24600452"  # change to your directory
manifest="$PWD/verification/tinsman-24600452.sha256"
(cd "$data" && shasum -a 256 -c "$manifest")
```

## Check our annular walks

Change the starting rule. Let the impala start at **any** prime within one jump of the inner circle, on the annular side. Can it get within one jump of the outer circle?

For the [path at jump length six](../paper/evidence/witnesses/k36-r80000000-w15782.json), use CMake 3.22 or later and a C++20 compiler with unsigned 128-bit integers. CMake fetches nlohmann/json 3.11.3 using Git. To build offline, add `-DFETCHCONTENT_SOURCE_DIR_NLOHMANN_JSON="$JSON_SOURCE"` to the first command with `JSON_SOURCE` set to that version’s absolute source directory.

```sh
cmake -S verification -B build/verify -DCMAKE_BUILD_TYPE=Release
cmake --build build/verify --target span_cert_check
build/verify/span_cert_check paper/evidence/witnesses/k36-r80000000-w15782.json
build/verify/span_cert_check paper/evidence/witnesses/k36-r73339843-w32768.json
```

Expect `span certificate PASS: points=10332` and then `points=30340`. [The checker](src/span_cert_check.cpp) tests the geometry, primes, jumps and both ends of each path. Either walk proves a crossing of its own annulus. Reaching its first prime from zero remains a separate question. As a control, give the checker [bad-point.json](fixtures/span_cert/bad-point.json). It should exit with status 1 at point index 1.

## Check the CPU upper bounds

The [independent CPU searches](direct-annulus/README.md) admit extra landing sites, including some composites. If even this larger graph has no crossing, the primes alone have none. At $K=40$ the inner and outer radii are 855,000,001 and 855,262,145. This bound is looser than Tinsman’s.

Use Python as above, a C++17 compiler with unsigned 128-bit integers and pthreads, a POSIX shell, `patch` and either `sha256sum` or `shasum`.

```sh
python3 -B verification/direct-annulus/verify.py --case k40
python3 -B verification/direct-annulus/cuts.py --case k40
```

The first checks the source identities, site count and recorded result. Look for `PASS k40` and `NO_CROSSING_IN_SUPERGRAPH`. The second checks the [64 pieces](direct-annulus/CUTS.md) and rejoins them. Look for `PASS native merge`. Use `high` or `lower` for the two $K=36$ cases. Each merge relies on the searches inside the pieces. To repeat those, see [the full sweep](direct-annulus/README.md#repeat-a-full-sweep). The largest covers 176,060,727,311,663 lattice sites.

Try [moving the outer circle by one unit](direct-annulus/thresholds/README.md). With Python alone, `python3 -B verification/direct-annulus/thresholds/check.py --case high` checks 10,332 jumps up to radius 80,015,787. The exclusion at 80,015,788 uses the *recorded* CPU maximum.

## Trace a result in the paper

| Question | First command from the repository root | What to look for |
|---|---|---|
| Which program produced the December $K=40$ row? | `python3 -B paper/evidence/tested-source/verify.py --case k40/k40-moat` | Source revision `9380e08b…` and recorded executable SHA-256 `1b30a9bc…`. [Source reconstruction](../paper/evidence/tested-source/README.md) checks five builds and 19 records without rebuilding the executable. |
| How many entries did the busiest tile need? | `python3 -B paper/evidence/reports/check.py` | [One report above 112](../paper/evidence/reports/README.md), five rebuilt reports and a check of the small disk. |
| What was the count at $K=32$? | `python3 -B verification/whole32/replay.py` | [64 strips](whole32/README.md), 103,711,268,594 reachable primes in the octant and agreement with the [four weighted GPU runs](source32/README.md). This checks the saved records. |
| How do the saved checks fit together? | `python3 -B paper/check.py` | [The evidence guide](../paper/evidence/README.md) lists the checks. Expect `Requested checks passed`. A fresh GPU scan and [the Lean proofs](../formal/README.md) are separate tasks. |

Use Python 3.10 or later with assertions enabled. The source reconstruction and `paper/check.py` also require the [separate FJ64 input](../distribution/README.md). For the other searches, see [the supplementary records](../paper/evidence/supplement/), [our walks from $1+i$](origin-walk/README.md) and [our annular walks](direct-walk/README.md).

## Test the checkers

```sh
cmake --build build/verify --parallel 2
cmake --build build/verify --target source32_check
ctest --test-dir build/verify --output-on-failure
```

Use the CMake configuration above. The [postflight tools](postflight/README.md) validate a run record, compare sampled tiles with independent calculations and check a supplied crossing. A `MOAT` result with 512 matching samples still depends on the unsampled tiles.

The [source propagation fixtures](fixtures/source_prop/) exercise the draft source and gap checks. Where the [schema](schemas/source-prop-fixture.schema.json) applies `composed_band_count_guard`, it requires 5 through 20 bands. Passing those tests establishes neither a complete inventory nor a negative certificate.

Here is a counterexample that caught two bugs. Set $K=1$ and draw circles of radii 1 and 3. The three primes in the octant have norms 2, 5 and 9.

```text
(1,1) → (1,2)       (0,3)
```

An earlier graph search dropped $1+i$ and reported `MOAT`. The boundary check started eight below an unsigned upper bound of four and examined no numbers at all.

```sh
build/verify/exact_global_uf --k-sq 1 --r-inner 1 --r-outer 3 --expect SPANNING
build/verify/bz_exact_check --k-sq 1 --r-inner 1 --r-outer 3
```

The first should find three primes, one edge and two components. The second **must fail with status 1**. The inner boundary interval contains 2, 3 and 4, including the norm of $1+i$. See the [graph and boundary tests](test_annulus_numbers.py), [tile tests](test_tile_numbers.py) and [sieve limits](../paper/evidence/lost-crossing/README.md).
