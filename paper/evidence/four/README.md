# How far can you get in five jumps?

Download [index.html](index.html) and open the file locally. Everything is in it, including the primes. The three pictures below will do if you prefer to work on paper.

1. Choose **35 → 47** and **Any inner prime**. Start at (15, 32). Can you get to the blue band? Try the suggested jumps or pick your own. If you get stuck, flood from all nine starts.
2. Change 47 to 48. At which point did your walk stop being a crossing? Did you lose a jump?
3. Move both circles. Choose **46 → 58** and try (19, 44). Five jumps suffice. Now keep these circles, choose **Origin** and flood from zero.

![The same landing at (17,42) reaches the first outer band and misses the second. A route in the third ring crosses but cannot be reached from the origin.](comparison.svg)

For given radii `r` and `R` the green band runs from `r` to `r + 2`, the blue one from `R − 2` to `R`. Endpoints count. We draw only the eighth of the plane where 0 ≤ x ≤ y. Reflections fill in the rest. To test a landing away from the axes, add the squares of its coordinates and test that number for primality. On the axis you need an ordinary prime with remainder three on division by four.

**The punch line.** At (17, 42) you are √2053 ≈ 45.31 units from the origin. You have lost nothing at all in moving the circle from 47 to 48. All 34 primes you could get to from the nine starts are still there. Now the blue band starts at 46. It takes just one more *unit of radius* to leave you stranded.

## Can I find the first moat by binary search?

Open **Move both circles together**. The jump is still two and the width is always twelve. The drawing stays at the same scale. The program starts from every square in the green band, tries every jump and draws a shortest crossing in red. If none exists it shows a path to the farthest prime it could reach.

| Inner radius | Can we get across? |
|---|---|
| 35 | Yes |
| 36 through 42 | No |
| 43 through 46 | Yes |

Looking at 35 and 46 alone I might have missed all seven moats in between. Try 36. I still have nine possible starts. They're a different nine. This time the impala can get to 31 primes. At 43 I can get across again, from a group the origin cannot reach.

The distinction matters in the large searches too. If I keep the **inner** circle still and move only the outer one, any path through the thicker ring has to cross the thinner one. That is a question on which binary search can work.

## Check the calculation

With Node 20 or newer, from this directory, run

```sh
node build.mjs
node verify.mjs ../../../formal/TileOp
```

[model.js](model.js) uses trial division and tests pairs of points. [verify.mjs](verify.mjs) uses a sieve and tries the twelve possible integer steps at each landing. Starting at zero it explores the full plane without a radial cutoff. At the end it compares the points in our eighth of the plane and the number of jumps to each point. It also checks all three rings, the two displayed routes and their correspondence with the lists in the proofs. Comparing source lists does not run Lean.

For the proofs see [Four](../../../formal/TileOp/Four.lean) and [FourCut](../../../formal/TileOp/FourCut.lean). The latter checks that a version of the whole algorithm, including packing up the reports and putting them back together, gives opposite answers in the first two rings. [Build instructions](../../../formal/).

Next, [remove a single jump](../errors/) and see if a mistake in your program could convince you that you had found a moat.
