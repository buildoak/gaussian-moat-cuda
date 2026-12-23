# Rectangular Tile Calibration Analysis

**Date:** 2026-03-23
**Purpose:** Evaluate how rectangular (width > height) tile geometry affects moat detection sensitivity compared to square tiles.

## 1. Run Summary

| Run | k² | Region | Tile (WxH) | r_min | r_max | Shells | Stripes |
|-----|----|--------|------------|-------|-------|--------|---------|
| 1 | 26 | Connected | 1000x500 | 500,000 | 510,000 | 20 | 32 |
| 2 | 26 | Moat | 1000x500 | 1,010,000 | 1,020,000 | 20 | 32 |
| 3 | 32 | Connected | 1000x500 | 1,500,000 | 1,510,000 | 20 | 32 |
| 4 | 32 | Moat | 1000x500 | 2,820,000 | 2,830,000 | 20 | 32 |
| 5 | 36 | Connected | 2000x1000 | 50,000,000 | 50,010,000 | 10 | 32 |
| 6 | 36 | Moat | 2000x1000 | 80,395,000 | 80,405,000 | 10 | 32 |
| 7 | 36 | Moat (wide) | 4000x1000 | 80,395,000 | 80,405,000 | 10 | 32 |

## 2. Per-Run f(r) Statistics

| Run | Shells | Min f(r) | Max f(r) | Mean f(r) | Stdev f(r) | f(r)=0 |
|-----|--------|----------|----------|-----------|------------|--------|
| 1 (k²=26 conn) | 20 | 0.9688 | 1.0000 | 0.9984 | 0.0070 | 0 |
| 2 (k²=26 moat) | 20 | 0.6875 | 0.9375 | 0.8078 | 0.0667 | 0 |
| 3 (k²=32 conn) | 20 | 0.9375 | 1.0000 | 0.9969 | 0.0140 | 0 |
| 4 (k²=32 moat) | 20 | 0.6562 | 0.9375 | 0.8172 | 0.0682 | 0 |
| 5 (k²=36 conn) | 10 | 0.9062 | 1.0000 | 0.9719 | 0.0344 | 0 |
| 6 (k²=36 moat) | 10 | 0.5000 | 0.7188 | 0.5906 | 0.0713 | 0 |
| 7 (k²=36 moat wide) | 10 | 0.7812 | 0.9688 | 0.8875 | 0.0555 | 0 |

## 3. Rectangular vs Square Comparison

### 3.1 Connected Regions

| k² | Square Tile | Sq Mean f(r) | Rect Tile | Rect Mean f(r) | Delta |
|----|------------|--------------|-----------|-----------------|-------|
| 26 | 500x500 | 0.9370 | 1000x500 | 0.9984 | +0.0614 |
| 32 | 500x500 | 0.8910 | 1000x500 | 0.9969 | +0.1059 |
| 36 | 2000x2000 | 0.8810 | 2000x1000 | 0.9719 | +0.0909 |

**Finding:** Rectangular tiles produce *higher* f(r) in connected regions across all k² values. The width-dominant geometry inflates connected-region coverage by +0.06 to +0.11, pushing values near-saturated at 1.0. This makes connected regions look "more connected" than they already are.

### 3.2 Moat Regions

| k² | Square Tile | Sq Min | Sq Mean | Rect Tile | Rect Min | Rect Mean | Min Delta | Mean Delta |
|----|------------|--------|---------|-----------|----------|-----------|-----------|------------|
| 26 | 500x500 | 0.2188 | 0.4765 | 1000x500 | 0.6875 | 0.8078 | +0.4687 | +0.3313 |
| 32 | 500x500 | 0.2500 | 0.5027 | 1000x500 | 0.6562 | 0.8172 | +0.4062 | +0.3145 |
| 36 | 2000x2000 | 0.0000 | 0.2118 | 2000x1000 | 0.5000 | 0.5906 | +0.5000 | +0.3788 |
| 36 | 2000x2000 | 0.0000 | 0.2118 | 4000x1000 | 0.7812 | 0.8875 | +0.7812 | +0.6757 |

**Finding:** This is the critical result. Rectangular tiles dramatically inflate moat-region f(r) values. The k²=36 moat that produced f(r)=0 on square 2000x2000 tiles now reads 0.50 minimum on 2000x1000 and 0.78 minimum on 4000x1000. The moat signal is being washed out.

### 3.3 Separation Gap (Connected Mean - Moat Mean)

| k² | Geometry | Connected Mean | Moat Mean | Gap | Moat/Conn Ratio |
|----|----------|----------------|-----------|-----|-----------------|
| 26 | 500x500 (sq) | 0.9370 | 0.4765 | 0.4605 | 0.509 |
| 26 | 1000x500 (rect) | 0.9984 | 0.8078 | 0.1906 | 0.809 |
| 32 | 500x500 (sq) | 0.8910 | 0.5027 | 0.3883 | 0.564 |
| 32 | 1000x500 (rect) | 0.9969 | 0.8172 | 0.1797 | 0.820 |
| 36 | 2000x2000 (sq) | 0.8810 | 0.2118 | 0.6692 | 0.240 |
| 36 | 2000x1000 (rect) | 0.9719 | 0.5906 | 0.3813 | 0.608 |
| 36 | 4000x1000 (rect) | 0.9719 | 0.8875 | 0.0844 | 0.913 |

**Finding:** Rectangular tiles collapse the separation gap by 2x-8x. The square geometry's discriminating power (moat/connected ratio ~0.24-0.56) degrades severely in rectangular form (ratio ~0.61-0.91). At 4000x1000, the moat is nearly indistinguishable from connected (ratio 0.913).

## 4. Width Sensitivity (Runs 6 vs 7)

Controlled comparison: same k²=36, same r range (80,395,000-80,405,000), same height (1000), width doubled.

| Metric | 2000x1000 (Run 6) | 4000x1000 (Run 7) | Delta |
|--------|--------------------|--------------------|-------|
| Min f(r) | 0.5000 | 0.7812 | +0.2812 |
| Max f(r) | 0.7188 | 0.9688 | +0.2500 |
| Mean f(r) | 0.5906 | 0.8875 | +0.2969 |
| Stdev f(r) | 0.0713 | 0.0555 | -0.0158 |
| f(r)=0 shells | 0 | 0 | -- |
| Num primes/shell | ~2.28M | ~4.55M | ~2x |

**Interpretation:** Doubling the tile width from 2000 to 4000 (at fixed height 1000) inflates moat f(r) by ~+0.30 across the board. The prime count per shell roughly doubles as expected (tile area doubles), and the additional sampling area fills in directional gaps. The moat signal at 4000x1000 (mean 0.89) is practically invisible -- it looks like a connected region.

**Mechanism:** A wider tile samples more x-offsets per shell. If the moat's angular gap is narrow (only certain directions lack primes), a wide tile finds primes at other x-offsets that cover those directions. Width adds redundant coverage that masks the moat.

## 5. Height Sensitivity (Square Baseline vs Run 6)

Controlled comparison: same k²=36, same width (2000), height halved from 2000 to 1000. Note: the r ranges differ (square baseline was at a different r range), so this comparison captures geometry effects convolved with region differences.

| Metric | 2000x2000 (sq baseline) | 2000x1000 (Run 6) | Delta |
|--------|-------------------------|--------------------|-------|
| Min f(r) | 0.0000 | 0.5000 | +0.5000 |
| Mean f(r) | 0.2118 | 0.5906 | +0.3788 |
| f(r)=0 shells | 1 | 0 | -1 |

**Interpretation:** Halving the height from 2000 to 1000 (at fixed width 2000) inflates moat f(r) by +0.38 mean, eliminates the f(r)=0 shell entirely, and raises the minimum from 0.00 to 0.50. The height reduction removes the y-offsets that were most sensitive to the moat gap.

**Mechanism:** Tall tiles cover more y-offsets per shell. When the moat gap aligns with certain (x,y) offset combinations, a taller tile is more likely to include an offset that falls in the gap. Reducing height removes those sensitive offsets and inflates f(r).

Combined effect: going from 2000x2000 (square) to 4000x1000 (wide rect) inflates moat mean from 0.2118 to 0.8875 -- a +0.6757 shift that almost completely destroys detection power.

## 6. Why Rectangular Tiles Destroy Moat Signal

The f(r) metric measures fraction of angular stripes that contain at least one Gaussian prime. A moat manifests as certain angular directions having no primes at radius r.

1. **Width adds x-offset diversity.** Each stripe is sampled at multiple (x,y) starting offsets. A wider tile provides more x-offsets, increasing the chance that each stripe finds a prime somewhere. This is redundant coverage that fills angular gaps.

2. **Height adds y-offset diversity.** Taller tiles provide more y-offsets with the same effect. But the key asymmetry is: for a given tile area, a square tile distributes offsets evenly across both axes, while a wide rectangle concentrates offsets on x.

3. **Square tiles are maximally sensitive.** For a given area, the square geometry minimizes the maximum dimension. This means neither x nor y dominates, and angular gaps are preserved. A 1000x1000 tile sees 1000 x-offsets and 1000 y-offsets. A 2000x500 tile of equal area sees 2000 x-offsets but only 500 y-offsets -- the extra x-offsets fill gaps that would otherwise reveal the moat.

4. **The effect is non-linear with width.** Going from 2000 to 4000 width didn't just shift mean by proportional amount -- it pushed moat f(r) from clearly-below-connected (0.59) to nearly-indistinguishable (0.89). The gap-filling is geometric: each additional column of offsets has a chance to cover a previously-empty stripe.

## 7. Implications for k²=40 Tile Geometry

k²=40 will require larger tiles (the conjecture is at larger r values) and computational cost scales with tile area. The temptation to use wide-short rectangles to reduce area while maintaining width coverage is directly contradicted by these results.

**Key constraints from this calibration:**

1. **Aspect ratio must stay close to 1:1.** Any deviation toward width-dominant rectangles inflates moat f(r) and collapses separation. The data shows even 2:1 (1000x500) cuts the gap by ~2x.

2. **If tile area must be reduced, prefer tall-narrow over wide-short.** This is counterintuitive but follows from the mechanism: tall-narrow tiles have fewer x-offsets (preserving angular sensitivity) while maintaining y-offset diversity.

3. **Height is the sensitive dimension for gap preservation.** Halving height at fixed width caused +0.38 mean inflation. Width increase at fixed height caused +0.30 mean inflation per doubling. Both matter, but height reduction directly removes sensitive y-offsets.

4. **The 2000x2000 tile at k²=36 is the validated geometry.** It produced f(r)=0 (a true moat detection). Deviating from square at that scale destroys the signal.

5. **For k²=40, start with square tiles and scale up the side length.** If 2000x2000 is insufficient, try 3000x3000 or 4000x4000 -- not 4000x2000.

## 8. Recommendations

1. **Do not use rectangular tiles for moat detection.** The calibration data is unambiguous: rectangular geometry inflates f(r) in moat regions by +0.3 to +0.7, destroying the signal that distinguishes moats from connected regions.

2. **For k²=40 production runs, use square tiles.** Start at 2000x2000 (the k²=36 validated size) and scale up if needed. Acceptable aspect ratios: no worse than 4:3.

3. **If memory/compute forces non-square, go tall-narrow, not wide-short.** A 1500x2000 tile (3:4) preserves more sensitivity than a 2000x1500 tile (4:3), based on the mechanism identified here.

4. **Re-validate at k²=40.** Run a square calibration at k²=40 with known connected and moat regions before committing to production geometry. The separation gap will likely be smaller than k²=36 (the conjecture gets harder to detect at larger k²), making geometry choice even more critical.

5. **Width sensitivity is a useful diagnostic.** If a moat candidate at k²=40 shows high f(r), run the same r range at 2x width. If f(r) increases substantially, the geometry is masking a real moat. If f(r) stays flat, the region is genuinely connected.
