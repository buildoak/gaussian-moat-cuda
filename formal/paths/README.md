# Give us the coordinates

Given a list of coordinates, can we verify a crossing without running the search again?

Take the first two jumps of the [calibration path](../../paper/evidence/witnesses/k36-r80000000-w15782.json) in §6.5.1.

```text
(6703874, 79718621)
(6703871, 79718626)
(6703870, 79718631)
```

Three units left and five up. The squared length is 34, within our limit of 36. Then one left and five up. The squared length is 26.

There is a small inconvenience. Is the first point a Gaussian prime? Both coordinates are nonzero. We have to show that

$$
6{,}703{,}874^2 + 79{,}718{,}621^2 = 6{,}400{,}000{,}460{,}749{,}517
$$

is prime. After that we have another 10,331 points to check.

## Try three points first

Keep the inner radius at 80,000,000. Put the outer one at 80,000,018. The first point lies within six of the inner circle and the third within six of the outer circle. These two jumps already give a crossing of this thinner annulus.

Run the [short tests](test_verify.py) from the repository root with Lean 4.22.0 and Python 3.10 or later.

```sh
python3 -B formal/paths/test_verify.py -v
```

One test checks the three points above. Another takes the six-point crossing at $K=4$ in §1.5. In the stretch $(19,44),(19,46),(20,47)$ try replacing the middle point with $(20,45)$. Both new jumps are legal. But $20^2+45^2=2425$ and Lean rejects the change. Other tests alter a primality certificate, a jump, a join, the jump count, a collar and a position in the list.

## Check the two complete walks

```sh
python3 -B formal/paths/verify.py calibration
python3 -B formal/paths/verify.py appendix
```

| Walk | Inner radius | Outer radius | Points | Jumps | Pieces |
|---|---:|---:|---:|---:|---:|
| [§6.5.1](../../paper/evidence/witnesses/k36-r80000000-w15782.json) | 80,000,000 | 80,015,782 | 10,332 | 10,331 | 41 |
| [§C.3](../../paper/evidence/witnesses/k36-r73339843-w32768.json) | 73,339,843 | 73,372,611 | 30,340 | 30,339 | 119 |

Allow tens of minutes or more for each walk. No GPU or extra packages are needed. To keep the generated Lean sources and their checksums, add `--save` followed by the path of a new directory. The two proofs use the same theorem names in separate builds.

[verify.py](verify.py) checks the SHA-256 of the original JSON bytes, reads the geometry and coordinates and proposes [Lucas certificates](../TileOp/PrimeCertificate.lean). To prove $n$ prime we supply a base and the complete factorisation of $n-1$ into primes already checked. The shorter walk uses 35,586 such proofs. The longer one uses 94,367. We can share a proof wherever the same prime occurs in two factorisations.

Each piece has at most 256 jumps. In [Walk.lean](../TileOp/Walk.lean), `of_check` checks the starting point, every landing, the jump lengths and the end of the piece. The last point of one piece must be exactly the first point of the next. In joining them we keep the common point once.

## What is proved?

In each build Lean checks four conclusions in the namespace `TileOp.PaperRoute`.

| Theorem | Meaning |
|---|---|
| `route` | The exact starting point, list of landings and endpoint form a walk of the stated number of jumps in the octant annulus. Each point is a Gaussian prime. Each jump has positive squared length at most 36. |
| `span` | The endpoints meet the two collar tests, giving a crossing of the full annulus. |
| `ordered` | A function of the Gaussian norm returns the position of every point in the list, starting at zero. |
| `different` | No point occurs twice. |

Why check positions? A walk can double back. But if a point appeared twice, its Gaussian norm would have to give two different positions. [WalkDistinct.lean](WalkDistinct.lean) proves the implication. The proof of a crossing does not require this additional check.

Each run builds its dependencies from source. Lean uses trust level zero, treats warnings as errors and reports the axioms of each conclusion. The [same three axioms](../README.md) are permitted as in the main library.

The link to a file is checked outside Lean. Python reads the coordinate literals back from the generated pieces, in the order used by the proof, and compares them point for point with the JSON. The [recorded digests](checked.csv) cover the original JSON bytes, the ASCII lines `a,b` each ending in a single line feed, and the generated Lean source manifest. With `--save`, the last digest is the SHA-256 of `SHA256SUMS`.

The proof establishes the crossing from those coordinates alone. It does not identify which program found them, show how to reach the first point from the origin or settle a negative verdict elsewhere.

## One more jump in §D.4

The calibration command also checks [Calibration.lean](Calibration.lean) against the compiled walk. From the last point, jump one unit left and five up to $(6{,}707{,}370,79{,}734{,}161)$. The theorem `extended` appends this jump to the original walk. The new point lies inside the original annulus. Its norm is prime by one more Lucas certificate.

With the inner radius fixed at 80,000,000, the extended walk gives a crossing at outer radius 80,015,787 (`span787`). It reaches the reported point in the wider annulus of outer radius 80,015,790 (`arrived790`). For the negative at 80,015,788, `exclude788` requires the CPU scan’s upper bound on the reachable norms in the wider graph. Lean checks this implication. The bound itself remains a computational result.

## The other two pairs of radii in §D.4

Run `python3 -B formal/paths/check_thresholds.py --verbose` to check [Thresholds.lean](Thresholds.lean) independently of the walk files.

With the inner radius fixed, try the reported point against two consecutive outer circles. At $K=36$ they have radii 72,772,312 and 72,772,313. At $K=40$ they have radii 855,208,013 and 855,208,014. In both cases the point lies in the first collar and falls short of the second. This is arithmetic alone (`point36`, `point40`).

A crossing at the smaller radius follows if a walk on Gaussian primes reaches the point from the inner collar of the wider annulus (`span36`, `span40`). Excluding a crossing at the larger radius requires only the upper bound on reachable norms in the wider graph used by the CPU search (`exclude36`, `exclude40`). The file proves each implication separately.

The same upper bound $M$ applies directly to every point reachable from zero (`origin36`, `origin40`). Each time the walk enters the annulus from inside the inner circle, it lands in the inner collar. Thereafter its norm stays at most $M$, too small to jump over the outer circle. This retains the bound before rounding to an integer radius.

## Which outer circles can we reach?

The three theorems `cutoffHigh`, `cutoff36` and `cutoff40` in [Thresholds.lean](Thresholds.lean) have two inputs apiece. The first, `bound`, comes from the wider search. The second, `yes`, is the positive crossing. Its type is the conclusion of `span787` for the extended walk and of the two generated `span` proofs below.

For an inner radius $r$ and each integer outer radius $R>r+12$, a crossing exists exactly when $R\le T$, with $T$ equal to 80,015,787, 72,772,312 or 855,208,013 in the three rows respectively. The radial intervals of the two collars are then disjoint. The argument uses the first arrival in the nearer collar (`narrower`). It applies even when $R$ is much larger than the radius of the scan.

For the first row, `originHigh` gives the corresponding bound before rounding. Every prime reachable from zero has norm at most $6{,}402{,}525{,}242{,}690{,}821$ under the same scan hypothesis. The walk that attains this norm begins in the inner collar.

## Reach the reported points on primes alone

The other two [walks in §D.4](../../verification/direct-annulus/thresholds/) give positive answers that can be checked independently of the scans. Run from the repository root.

```sh
python3 -B formal/paths/test_adjacent.py -v
python3 -B formal/paths/adjacent.py lower
python3 -B formal/paths/adjacent.py k40 --out /path/to/new-directory --jobs 4
```

The short test repeats two points of the walk in §1.5 until four pieces are needed. It checks assembly, recovery after damage to a compiled piece and rejection of an altered source. In the second command Lean checks 36,305 jumps and distinctness, as for the first two walks above.

The last command is substantially larger. Plan for several hours and several GiB of free disk space. [adjacent.py](adjacent.py) uses the same prime and jump proofs as [verify.py](verify.py). It prepares primality certificates, writes 1,202 pieces of at most 256 jumps and reads the coordinate literals back against the input. It then compiles the shared primality results and checks the independent pieces. Only the final module joins the 307,611 jumps. Check the printed type of `span` and the axiom reports for `route` and `span`. This run omits the additional proof of distinct positions. A crossing needs no such condition.

Use `--prepare-only` to stop before checking the pieces. A file `READY.json` indicates only that the sources are ready. To continue your own local build, repeat the last command with `--resume` and the same directory. Never resume from someone else's cache. Each reused object is checked against a local completion record. A successful final check writes `VERIFIED.json`. The result at the next integer radius still depends on the wider search.

## Put the walk and the bound together

Suppose the CPU is right about the largest squared distance reached from the inner collar. Could an extra composite have helped us get there? A walk on primes to the same point settles the matter. [Endpoints.lean](Endpoints.lean) derives the two conclusions below from exactly the same checked list.

* `Reached` gives a walk on primes to the recorded point in the wider annulus, the squared distance of that point and a crossing at the smaller radius of the pair. No result of a search is assumed.
* `Conclusions` takes **one additional hypothesis**. The CPU’s bound must hold for all arrivals in the wider candidate graph. The maximum is then attained in the prime graph and in the candidate graph. For the same inner circle and disjoint collars we obtain the complete set of integer outer radii admitting a crossing. We also get an upper bound for reachability from zero. The maximum in the annulus need not be reachable from zero.

The short commands inspect the inputs and check the argument with the route as a hypothesis.

```sh
python3 -B formal/paths/test_link.py -v
python3 -B formal/paths/check_endpoints.py --verbose
```

To supply the actual route proofs, choose a row. Run [link.py](link.py) from the repository root, giving each proof a new directory outside the repository. These commands include the walk proof. There is no need to run the earlier commands first.

```sh
python3 -B formal/paths/link.py high  --out ../proof-high  --jobs 2
python3 -B formal/paths/link.py lower --out ../proof-lower --jobs 2
python3 -B formal/paths/link.py k40   --out ../proof-40    --jobs 4
```

| Input | Crosses at | Outer radius of the scan | Final theorems |
|---|---:|---:|---|
| Original list and one more jump | 80,015,787 | 80,015,790 | [reachedHigh and exactHigh](LinkHigh.lean) |
| Six-unit jumps, lower annulus | 72,772,312 | 72,772,328 | [reached36 and exact36](LinkLower.lean) |
| Squared jump limit 40 | 855,208,013 | 855,262,145 | [reached40 and exact40](Link40.lean) |

The [input table](inputs.csv) records the geometry, jump count, Lucas proofs and digests for each original list. The first row records the original test with outer radius 80,015,782. Its last prime is at distance 80,015,776.312 to three decimal places. [Calibration.lean](Calibration.lean) supplies the extra jump afterwards. The source manifest covers the shared proofs, the pieces and the module that joins them. It omits the optional distinctness proof, so its digest differs from the one in [checked.csv](checked.csv).

If you have already run the large `adjacent.py k40` check, supply its working directory to `link.py k40` and add `--resume`. Use only your own local build. A successful final application prints the two theorem types, checks their axioms and writes `LINKED.json`. The machine computation of the upper bound is a [separate check](../../verification/direct-annulus/).

## Why move both circles by one?

The 15 May calculation reached its time limit. Even if it had finished, the prime at (494469694, 697513249) would have failed the separate boundary check. Try both pairs of radii from §C.4.

```sh
python3 -B paper/evidence/reports/one.py
python3 -B formal/paths/check_shift.py --verbose
```

[Shift.lean](Shift.lean) first proves primality of the Gaussian norm by a Lucas certificate. Look at `one_unit` and `same_start`. Moving both circles out by one changes the boundary check. The same prime remains in the inner collar. Before the move, no lattice step of squared length at most 40 took us inside the inner circle. After the move five do. Their Gaussian norms have proper divisors 229, 3, 2141, 509 and 2 in the order given by `five_landings`. Thus even with the new radii, no one jump from a prime inside the circle can get us to this particular starting point. We can make this check without assuming either scan result.

## May the walk leave the annulus?

In §7.5 we try to connect two crossing walks in the full plane. How could an annular test possibly exclude every such connection? Run the following command from the repository root.

```sh
python3 -B formal/paths/check_entry.py --verbose
```

[LastEntry.lean](LastEntry.lean) allows any set of lattice points. It starts from a point of the inner collar. Thereafter the walk is free to go anywhere. The question is whether some such walk can reach the beginning of the outer collar or go farther.

* `from_collar` proves what happens if the annular test gives a negative. After every jump we are below the outer collar. If we are in the annulus we can also get there by staying in it, possibly from a different starting point.
* `unrestricted_iff` gives both directions. `fold_iff` then uses Gaussian symmetry to reduce the test to one octant.
* `nine_starts` uses the exhaustive [35 to 48 example](../TileOp/FourCut.lean) from §1.5. `separate` applies it to the two overlapping annuli. For a different proof compare `separate_crossings` in [FixedWidth.lean](../TileOp/FixedWidth.lean).

## A jump we cannot get to (§2.3)

Try the [six-prime calculation](../../paper/evidence/cut/) before running the larger proofs. Use `python3 -B formal/paths/check_cut.py`. The proof in [Cut.lean](Cut.lean) covers the plane. It checks that we can jump across the line and that a walk from zero cannot visit either endpoint. No run of the detector enters the proof.

## Can we fill the gaps in the May search?

In §§6.1.1 and D.4 an annulus of fixed width 32,768 slides from one position to another. Neither of the two annuli contains the other. We compare them with a wider and a narrower one instead. In the wider one we know a path. In the narrower one we have an obstruction. See [the two adjacent positions](../../paper/evidence/search-cost/).

~~~sh
python3 -B formal/paths/check_translate.py
python3 -B formal/paths/may.py --out ../proof-may --jobs 2
~~~

The first command checks the deductions in [Translate.lean](Translate.lean) with the crossing supplied as a hypothesis. The second checks the 36,954 jumps in [the long walk](../../paper/evidence/search-cost/translate.json) and supplies that crossing. It builds 145 pieces with 113,129 primality certificates including shared dependencies. Use a fresh directory. As above, `--resume` is only for your own local build.

The first application, [LinkMay.lean](LinkMay.lean), concerns the entire interval. Look at the two printed statements.

* `mayPositive` gives all 113 crossings with no assumption on the CPU scan.
* `mayExact` classifies the 129 positions. It needs the same upper bound as `exact36` in [LinkLower.lean](LinkLower.lean). The 16 exclusions all use that one fact.

Where exactly does the last positive walk start? [TrimMay.lean](TrimMay.lean) goes back to the coordinates. Number the starting prime 1. Prime 42 lies inside the inner circle of radius 72,739,544. Prime 43 lies in the collar. We retain it and every subsequent prime, leaving 36,912 jumps. The proof checks the whole suffix, since showing that the first jump took us outside the circle would still leave open the possibility of a return. The three distances in §D.4 are checked to the nearest thousandth by squaring integer bounds. Both applications are recorded in `LINKED.json`.

The lemma `three36` compares the two answers at 72,739,496 and 72,739,560 with a positive at 73,339,843. Its last argument is the separate crossing checked by the `appendix` command above. All three widths are the same.
