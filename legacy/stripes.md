# Do 32 narrow strips make one wide one?

[History](README.md) · March 2026

Ask 32 farmers whether each can cross his own field. Everyone says no. Now take the fences down.

## Keep the fences

The Independent Strip Ensemble (ISE) of `9629d0a` and `632093b` asked a useful, cheaper question. At a given radius, **what fraction of strips have any inner-to-outer connection?** Each strip gets one vote, however many crossings it has. See `research/2026-03-21-independent-strip-method.tex` and `tile-probe/crates/ise/src/orchestrator.rs`. The earlier Rust probe became `lb-probe` and was deprecated at `2ea4df0`.

We had to fix the electorate first. `34c25ad` included primes at the exact jump limit on a face. `330089a` left room between expanded strips. `7c030ec` stopped placing half the strips at mirror images of the others. The norms at (a, b) and (a, −b) agree. Even distinct non-overlapping locations would need an argument before we could multiply failure probabilities.

```sh
rev=$(python3 legacy/resolve.py a2ed2f8) &&
git show "$rev:research/2026-03-22-calibration-manifest.md" |
grep -E '^\| k(26|32|36)-moat-dense .*COMPLETE'
```

Read the minimum fractions in the three rows. Expect 0.2188, 0.2500 and 0.0000. At K = 36 all 32 strips failed together once in 500 shells. No such zero appeared in 300 shells at 26 or 400 at 32. A zero is still a vote from the sampled fields. A route crossing sideways could elude every farmer.

The kernel changed too. Follow `aaf4c63` and `2f7dae7` in `tile-probe/crates/moat-kernel/src/scanline.rs` for scanning rows and looking up primes by bitmap and rank. The standalone CUDA counterpart starts at `0720417` in `src/tile_kernel.cuh`, with the row sieve at `35f3b0e` in `src/row_sieve.cuh`.

## Take the fences down

The fat-stripe program at `6e25e81` joined neighbouring tiles and looked for a component reaching both radial ends. Now move the whole rectangle sideways. If its nearest corner is (3, 4), asking for a point at radius 3 makes the task impossible before we even look for primes. The nearest radius is 5.

`830dabc` corrected the thresholds in `tile-probe/crates/fat-stripe/src/orchestrator.rs`. The earlier off-axis verdicts are unusable. Read the replacement probes in the experiment at `ac0e8f9`.

```sh
rev=$(python3 legacy/resolve.py ac0e8f9) &&
git show "$rev:research/2026-03-25-k40-fat-stripe-experiment.md" |
grep -E '^\| P(2-0[78]|3-0[1-6]) ' | cut -d '|' -f 2-4
```

At K = 40 expect `BLOCKED` at 850 million, `CONNECTED` at 800 million and six `BLOCKED` readings from 5° to 45° near 1.05 billion. Six directions cannot establish the report's stronger assertion about every angle. Even a wide strip has sides.

[Next · Move the joins onto the GPU](gpu.md)
