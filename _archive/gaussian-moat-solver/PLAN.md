# sqrt(36) Reproduction Plan

## Goal

Reproduce Tsuchimura's sqrt(36) result on Mac Mini M4 Pro (10 P-cores, 24GB RAM).

**Target:** Confirm that the connected component of Gaussian primes reachable from 1+i with step size k < 6.0 is *finite*, with farthest reachable point at norm < 80,015,782^2 = 6.4e15.

**Success criteria:**
- Upper-bound variant: confirm finiteness at distance < 80,015,782 in under 30 minutes
- Lower-bound variant: find the actual moat distance (estimated 10-40 hours)
- Reproduce intermediate checkpoints: sqrt(26) component size = 14,542,615,005, sqrt(32) component size = 103,711,268,594

---

## Tsuchimura's Algorithm (grounded in METR04-13 paper)

### Band-Region Method

Tsuchimura's core insight: you do not need all Gaussian primes in memory simultaneously. Process them in ascending norm order, maintaining only a sliding "band" of width k in norm-distance space.

**Band Bn** = {z in C : |xn| - k <= |z| <= |xn|, 0 <= arg z <= pi/4}

where xn is the most recently added Gaussian prime. The band contains approximately k * |xn| / (2 * ln |xn|) Gaussian primes at any given moment.

**Step-by-step:**
1. Generate Gaussian primes x1, x2, ... in ascending norm order (|x1| < |x2| < ...)
2. For each new prime xn+1, find all existing primes xi in the band where |xn+1 - xi| < k
3. Merge components using union-find (arborescence variant)
4. Evict primes whose norm falls outside the band: discard xi where |xi| < |xn+1| - k
5. Track the component containing the origin (1+i)

**Band size estimate at sqrt(36) scale:** The annular band at distance r=80M has norm-space width r^2 - (r-k)^2 = 2rk - k^2 ~ 960M norms. Using the prime-counting estimate for Gaussian primes in the first octant: ~annulus_width / (2 * ln(r^2)) ~ 960M / (2 * 36.3) ~ **13.2M octant primes in band**. At ~120 bytes/entry (coordinates + component ID + hash overhead), this is **~1.5 GB of working memory**. Still well within the 24GB M4 Pro limit, but significantly more than a naive estimate. Compare to ~11 TB for a full bitmap approach.

**Note:** Earlier analyses cited ~540K primes using the formula k*r/(2*ln(r)), which is incorrect -- the correct formula uses the norm-space annulus width (2rk - k^2) divided by (2 * ln(norm_bound)).

### Arborescence (Directed Union-Find)

Tsuchimura uses a directed-tree variant of union-find where:
- Each component forms a tree with pointers directed toward the root
- The root is always the prime with the **highest norm** in the component
- When a new prime xn+1 is added, it becomes the new root of any component it merges into
- This means path compression works toward the newest (highest-norm) prime

**Advantage:** The root of the origin component always tells you the "farthest reachable point." When this root falls outside the band (|root| < |xn| - k), the component has stopped growing -- a moat has been found.

### Upper-Bound Variant (5x faster than full sweep)

Instead of starting from the origin and sweeping outward:
1. **Assume** all primes up to distance D are connected (the "virtual interior" assumption)
2. Start generating primes from norm D^2 outward
3. Any prime within distance k of the virtual interior boundary joins the "origin" component
4. If the origin component's root falls behind the band (stops growing), a moat exists at or before distance D

**Binary search strategy:** Start with D = 80,015,782 (Tsuchimura's known bound). If moat confirmed, try D/2. Binary search to bracket the exact moat distance.

**Wall times from paper:**
- sqrt(34) full sweep: 130 hours on 38 CPUs
- sqrt(36) upper-bound only: 26 hours on 38 CPUs
- Estimated on M4 Pro with optimizations: **5-15 minutes** for upper-bound confirmation

### Sieve Method

Tsuchimura generates Gaussian primes from ordinary (rational) primes:
1. **Rational sieve** (segmented Eratosthenes) generates primes up to norm bound
2. **Cornacchia's algorithm** decomposes primes p = 1 (mod 4) into a^2 + b^2 = p
3. **Inert primes** p = 3 (mod 4) contribute (p, 0) with norm p^2
4. **Ramified prime** p = 2 contributes 1+i with norm 2

Prime generation was ~75% of Tsuchimura's total compute time. His 38-CPU cluster dedicated 36 CPUs to parallel sieving and 1 CPU to connectivity testing.

### Parallelization

- **Sieve:** Embarrassingly parallel. Divide norm ranges across CPUs. No inter-CPU communication.
- **Connectivity:** Sequential (primes must arrive in norm order). Single CPU.
- **Scheduling:** One CPU as task scheduler distributing norm ranges.

---

## Our Implementation

### Architecture

```
gaussian-moat-solver/
  src/
    lib.rs
    sieve/
      mod.rs
      donut_block.rs         -- PORT: 112x optimized wheel-sieve (464 lines, production quality)
      rational.rs            -- PORT: segmented Eratosthenes for rational primes
      prime_stream.rs        -- REWRITE: streaming with cached base primes + parallel segments
    connectivity/
      mod.rs
      union_find.rs          -- PORT: ConcurrentUnionFind (lock-free, 310 lines)
      band_processor.rs      -- REWRITE: Tsuchimura band-region logic (clean implementation)
    math/
      mod.rs
      gaussian.rs            -- PORT: GaussianPrime { a: i32, b: i32, norm: u64 }
      cornacchia.rs          -- PORT: Cornacchia + Tonelli-Shanks decomposition
      offsets.rs             -- NEW: precomputed neighbor offset tables for each k^2
    runner/
      mod.rs
      lower_bound.rs         -- NEW: full sweep from origin
      upper_bound.rs         -- NEW: virtual interior binary search
      validation.rs          -- ADAPT: validation ladder checkpoints
  examples/
    sqrt26_reproduce.rs      -- Milestone M2 acceptance test
    sqrt36_upper.rs          -- Milestone M5 acceptance test
    sqrt36_full.rs           -- Milestone M6 acceptance test
  benches/
    sieve_bench.rs
    connectivity_bench.rs
  Cargo.toml
```

**Port vs rewrite rationale:**
- **DonutBlockSieve:** Port verbatim. 112x measured speedup, production quality, well-tested.
- **ConcurrentUnionFind:** Port verbatim. Lock-free with path-splitting, proven correct.
- **SegmentedPrimeStream:** REWRITE. Contains the perf bug (redundant base prime computation). New version caches base primes at creation time and parallelizes segment processing with Rayon.
- **Band processor:** REWRITE. Old `segmented_moat.rs` had hardcoded constants and brittle component tracking. Old `tsuchimura_bfs_v2.rs` (597 lines) has good spatial grid logic to reference but needs clean integration with new sieve pipeline.
- **Upper-bound runner:** NEW. The existing `tsuchimura_runner_v2.rs` had the interface but wasn't production-ready.

### Sieve

**Primary sieve: DonutBlockSieve** (our 112x optimization)
- Wheel factorization: mod-10 wheel eliminates ~50% of residue classes
- Compressed indexing: (a mod 10, b mod 10) mapped to compressed columns
- Block processing for cache efficiency
- Measured: 157ms -> 1.4ms at norm 1e7

**Prime streaming: SegmentedPrimeStream v2** (REWRITE to fix perf bug)

The perf bug: every `fill_next_segment()` calls `simple_sieve(sqrt(hi))` from scratch, creating O(N^1.5/segment_size) scaling. At sqrt(26) scale, 30% of wall time is wasted. At sqrt(36) scale, 50-70% would be wasted.

**Fix:**
1. Pre-compute base primes once to sqrt(norm_bound) at stream creation
2. Store as persistent field, pass to segment processing
3. Parallelize segment sieving with Rayon (10 P-cores)
4. Expected improvement: 10-40x combined (cache + parallelism)

**Parallelization strategy:**
- Divide norm range into segments of ~100M norms each
- Each segment: sieve rational primes -> Cornacchia decomposition -> sort by norm
- Rayon parallel iterator across segments (embarrassingly parallel)
- **Merge strategy:** Use a k-way merge of pre-sorted segment buffers. Each Rayon worker fills a segment buffer; a single consumer thread drains buffers in ascending norm order using a min-heap of (norm, segment_index) cursors. This produces a globally sorted stream without materializing all segments in memory simultaneously. Double-buffering: while consumer processes segment N, workers fill segment N+k..N+2k.
- Connectivity processing remains single-threaded (sequential dependency on ascending norm order)

### Connectivity (Band-Region Union-Find)

**Union-find variant:** ConcurrentUnionFind with path-splitting and union-by-rank.
- Packed (parent, rank) in AtomicU64 for lock-free CAS operations
- Path-splitting compression (better than path-halving for concurrent access)
- We use ConcurrentUF even in single-threaded mode (negligible overhead, avoids maintaining two implementations)

**Band processor algorithm:**
```
initialize: band = HashMap<(i32, i32), ComponentId>
             uf = ConcurrentUnionFind::new(capacity)
             origin_component = None

for each prime p in ascending norm order:
    // Add to band
    band.insert((p.a, p.b), uf.make_set())

    // Check all neighbor offsets
    for (da, db) in OFFSETS[k_squared]:
        if let Some(&neighbor_id) = band.get(&(p.a + da, p.b + db)):
            uf.union(p.component_id, neighbor_id)

    // Track origin component
    if p == (1, 1):
        origin_component = Some(p.component_id)

    // Evict primes outside band
    evict primes where |z| < |p| - k

    // Check termination
    // NOTE: We do NOT check root position (root is arbitrary under union-by-rank).
    // Instead, track max_norm_in_origin_component separately.
    if current_distance - sqrt(max_norm_in_origin_component) > k:
        // Origin component hasn't grown in a full band width -- moat found
        return MoatFound(sqrt(max_norm_in_origin_component))
```

**Spatial lookup:** Use HashMap keyed by (a, b) coordinates. At sqrt(36) scale (distance 80M), the band contains ~13M octant primes. HashMap with 13M entries has O(1) amortized lookup but significant memory overhead (~1.5 GB with standard HashMap). Consider: (a) `FxHashMap` for faster hashing, or (b) a flat grid index if coordinate range is bounded within the band. The grid approach uses less memory but requires careful coordinate remapping as the band slides.

**Eviction strategy:** Every N insertions (N = 4096, amortized), scan band and remove primes where |z| < current_norm_sqrt - k. Use `HashMap::retain()`. At ~13M entries in the band at sqrt(36) scale, each retain scan costs ~13M comparisons. Amortized over 4096 insertions: ~3200 comparisons per insertion. At scale this may become non-trivial (~5-10% overhead). Alternative: maintain a sorted eviction queue (BTreeMap or VecDeque sorted by norm) for O(1) amortized eviction of the oldest primes.

**Parity optimization:** For Gaussian primes from p = 1 (mod 4), a+b is always odd. This means valid neighbor offsets between two such primes must satisfy da+db is even. This halves the offset count from 56 to ~28 in the full plane (10 octant offsets for k^2 < 36).

**Edge case: 1+i (the origin prime).** The prime 1+i has a+b = 2 (even parity), so edges incident to 1+i require odd-parity offsets (da+db odd). This means the neighborhood of 1+i must be computed with the complementary offset set. In practice, 1+i is only relevant during the initial bootstrap phase (norm 2). Once the origin component grows beyond norm ~10, all subsequent primes have odd parity. Implementation: special-case the first few primes (norm <= 5) with full offset checking, then switch to parity-pruned offsets for all subsequent primes.

### Upper-Bound Variant

**Algorithm:**
1. Set initial distance D = 80,015,782 (Tsuchimura's bound)
2. Create a "virtual interior" component containing all primes with norm < D^2
3. Generate primes from norm D^2 - k*D (band overlap) to D^2 + search_radius
4. Any prime within distance k of a prime at norm < D^2 joins the virtual interior component
5. If the virtual interior component's root falls behind the band, moat exists at or before D
6. Binary search: if moat found at D, try D/2. If not found, try 3D/4. Bracket to precision epsilon.

**Key implementation detail:** The virtual interior boundary is a circle of radius D. Primes just outside this circle need to check if any prime just inside the circle is within distance k. We model this by seeding the band with all primes in the overlap zone [D-k, D].

**Expected performance:**
- Band at distance 80M: ~13M octant primes in the overlap zone (norm-space annulus width ~960M)
- Base sieve: sqrt(6.4e15) ~ 80M rational primes, ~80MB memory, ~1 second
- Segmented sieve of 960M norm range: ~260 seconds (59K segments) with cached base primes
- Cornacchia on ~13M split primes in the band: ~20 seconds
- Connectivity on ~13M octant primes: ~30-60 seconds (dominated by HashMap operations)
- **Total: ~5-10 minutes per distance probe**
- Memory: ~1.5 GB for band HashMap + ~80 MB for base primes = ~1.6 GB peak

**Binary search budget:** log2(80M) ~ 27 probes. At 5 min each: ~2.25 hours. In practice, 10-15 probes suffice for useful precision.

### Offset Table

Precomputed at compile time for k^2 = 36 (strict inequality, so norm < 36):

| Octant offset (da, db) | Norm | Notes |
|-------------------------|------|-------|
| (1, 1) | 2 | |
| (2, 0) | 4 | |
| (2, 2) | 8 | |
| (3, 1) | 10 | |
| (3, 3) | 18 | |
| (4, 0) | 16 | |
| (4, 2) | 20 | |
| (4, 4) | 32 | |
| (5, 1) | 26 | |
| (5, 3) | 34 | Critical: distinguishes k^2>=35 from k^2=34 |

**10 octant offsets**, 16 first-quadrant offsets, 56 full-plane offsets.

**Critical finding:** p(k) is IDENTICAL for k^2 in [35, 36). The offsets (6,0) and (0,6) have norm exactly 36 and are excluded by strict inequality. Running at k=5.9999 gives the same connectivity graph as k=sqrt(35).

### Validation Ladder

Reproduce Tsuchimura's exact intermediate results before attempting sqrt(36).

| Checkpoint | k^2 | Norm Bound | Expected Component Size | Expected Farthest | Source |
|------------|------|-----------|------------------------|-------------------|--------|
| V1: Tiny | 20 | 1e8 | subset (validation) | -- | old codebase |
| V2: sqrt(26) | 26 | 1.03e12 | 14,542,615,005 | 943,460 + 376,039i | Tsuchimura Table 2 |
| V3: sqrt(32) | 32 | 7.97e12 | 103,711,268,594 | 2,106,442 + 1,879,505i | Tsuchimura Table 2 |
| V4: sqrt(34) UB | 34 | -- | finite | < 24,289,452 | Tsuchimura Table 2 |
| V5: sqrt(36) UB | 36 | -- | finite | < 80,015,782 | Tsuchimura Table 2 |
| V6: sqrt(36) full | 36 | -- | exact | exact | our contribution |

**V1** confirms basic correctness at small scale (seconds).
**V2** is the critical validation gate (estimated 6 min with optimized code, matches our previous exact reproduction at 365s).
**V3** is a stretch validation (estimated 1-3 hours).
**V4** and **V5** use the upper-bound variant.
**V6** is the final goal.

---

## Milestones

| # | What | Acceptance Criteria | Effort |
|---|------|-------------------|--------|
| M1 | Project scaffold + sieve | `cargo test` passes. DonutBlockSieve ported and benchmarked. SegmentedPrimeStream v2 with cached base primes. Cornacchia decomposition. Generate Gaussian primes to norm 1e8 in < 0.5s. | 1 day |
| M2 | Band-region connectivity + V1/V2 | Band processor with union-find. Reproduce sqrt(26) exactly: component size = 14,542,615,005 in < 10 min. | 1-2 days |
| M3 | Parallel sieve pipeline | Rayon-parallelized segment processing. 5-8x speedup on sieve. sqrt(26) in < 2 min. | 1 day |
| M3.5 | Calibration checkpoint | Measure actual throughput and memory at sqrt(26) and sqrt(32). Compare with estimates. Re-forecast M4-M6 timelines based on measured data, not paper-scaled projections. | 0.5 days |
| M4 | Upper-bound variant | Virtual interior seeding. Single-probe at D=80M completes in < 15 min. Confirm sqrt(36) moat exists. | 1 day |
| M5 | Binary search + V4/V5 | Binary search bracketing. Reproduce sqrt(34) upper bound < 24,289,452. Reproduce sqrt(36) upper bound < 80,015,782. | 1 day |
| M6 | Full lower-bound sqrt(36) | Optimized full sweep from origin. Find exact moat distance. Estimated 10-40 hours runtime depending on where moat appears. Checkpointing for resume. | 2-3 days (code) + runtime |
| M7 | Validation report | Document exact results, compare with Tsuchimura, publish-ready. | 1 day |

**Total estimated effort:** 8-10 days of development + sqrt(36) full sweep runtime.

---

## Dependencies

```toml
[dependencies]
rayon = "1.10"           # Parallel sieve processing (essential)
bitvec = "1.0"           # Memory-efficient bitmaps for sieve (essential)
clap = { version = "4", features = ["derive"] }  # CLI (essential)
serde = { version = "1", features = ["derive"] }  # Checkpoint serialization
bincode = "1.3"          # Binary serialization for checkpoints
chrono = "0.4"           # Timestamps in logs
anyhow = "1.0"           # Error handling (ergonomic Result types)
tracing = "0.1"          # Structured logging
tracing-subscriber = "0.3"  # Log output formatting
rustc-hash = "2.1"       # FxHashMap for faster hashing (13M-entry HashMap)

[dev-dependencies]
criterion = "0.5"        # Benchmarking
```

**Excluded from old codebase:** ratatui, crossterm (TUI), memmap2, num-complex (unused). Clean solver, no visualization.

**Note on `rustc-hash`:** Standard HashMap uses SipHash (DoS-resistant but slow). With 13M entries in the band, FxHashMap provides ~2x faster lookups. Since we control all inputs (no adversarial data), the faster hash is safe.

---

## Risks & Mitigations

### R1: Perf bug in ported sieve code
**Risk:** Accidentally carrying over the redundant base-prime recomputation.
**Mitigation:** M1 acceptance test includes benchmark at norm 1e9 -- rate must not degrade below 80% of peak. Integration test verifies base primes are computed exactly once.

### R2: sqrt(26) reproduction mismatch
**Risk:** Off-by-one errors in band eviction or neighbor offsets produce different component size.
**Mitigation:** Validate at multiple intermediate norms against old codebase results. Cross-validate octant offsets against enumerated table. Unit test: offset count at k^2=36 must be exactly 10 (octant).

### R3: Upper-bound variant correctness
**Risk:** Virtual interior assumption may miss edge cases (e.g., component connects through the interior boundary in unexpected ways).
**Mitigation:** Validate by running upper-bound at sqrt(26) and checking it gives a consistent bound with the known exact answer. The upper bound should be >= 1,015,638 (the actual farthest point).

### R4: Memory pressure at sqrt(36) full sweep
**Risk:** 24GB RAM is limited. Corrected band size estimate: ~13M octant primes at distance 80M = ~1.5 GB for HashMap storage. Base primes to sqrt(6.4e15) need ~80MB. Rayon thread stacks and segment buffers add ~200MB. Total: ~2 GB peak.
**Mitigation:** 2 GB is well within 24 GB limit. However, if the moat distance is much larger than 80M (unlikely given Tsuchimura's upper bound), the band could grow. At distance 200M the band would hold ~33M primes (~4 GB). Add memory monitoring in the band processor; if usage exceeds 8 GB, log a warning and consider switching to a more compact representation (e.g., parallel arrays instead of HashMap).

### R5: Full sweep runtime uncertainty
**Risk:** If the actual moat distance is near 80M, the full sweep could take 25+ days.
**Mitigation:** Run upper-bound binary search first (M5) to bracket the moat distance. This tells us whether the full sweep is feasible. If moat is beyond ~20M distance, we report the upper-bound result and flag the full sweep as a multi-week computation.

### R6: p(k) identity near k=6
**Risk:** The connectivity graph at k=5.9999 is identical to k=sqrt(35)=5.916 due to no new offsets in this range. This is correct behavior but may confuse validation.
**Mitigation:** Document this clearly. The (6,0) offset has norm exactly 36, excluded by strict inequality. Our result at k=5.9999 should match Tsuchimura's k=6.0 result.

### R7: Arborescence vs standard union-find -- termination logic
**Risk:** Tsuchimura uses arborescence where root = highest-norm prime, enabling elegant termination detection (root falls outside band = moat found). Our ConcurrentUF uses union-by-rank where the root is arbitrary and may not be the highest-norm prime.
**Mitigation:** We do NOT rely on root position for termination. Instead, we maintain a separate `max_norm_in_origin_component: u64` field that is updated on every `union()` call involving the origin component. Termination condition: if `current_band_lower_bound > sqrt(max_norm_in_origin_component)`, the origin component has not grown for an entire band width -- moat found. This is semantically equivalent to Tsuchimura's arborescence-based check but works with any UF variant.

**Alternative:** Implement a thin arborescence wrapper that enforces root = highest-norm. This is trivial (on union, always make the higher-norm node the new root) but sacrifices path compression quality. We use the separate-tracking approach for better amortized UF performance.

---

## Paper Ambiguities (Flagged)

1. **Eviction timing:** Paper says discard primes where |xi| < |xn| - k, but unclear whether this is checked per-insertion or batched. We batch every 512 insertions (measured as negligible overhead).

2. **Tie-breaking at equal norms:** When multiple Gaussian primes have the same norm, the arborescence root assignment is ambiguous. Our approach: process in lexicographic order (a, b) within same norm. Does not affect correctness of component membership.

3. **Hash key collision:** Paper mentions using imaginary part b as hash key for spatial lookup. We use full (a, b) coordinates as HashMap key, which is unambiguous.

4. **Floating-point tolerance and boundary convention:** Paper uses "k + 1e-3 tolerance" in some comparisons, and the cross-reference segmented algorithm uses `<=` with tolerance. **Our convention: strict integer inequality `dx^2 + dy^2 < k^2`** where k^2 = 36. No floating-point involved in connectivity decisions. This means (6,0) is excluded (norm exactly 36). This convention must be enforced consistently across all modules -- sieve offset tables, connectivity checks, and validation assertions. Any mismatch causes silent correctness errors that only manifest at large scale.

5. **Segment boundary handling in upper-bound variant:** Paper does not specify how to handle the virtual interior boundary precisely. Our approach: seed band with all primes in [D-k, D+epsilon] norm-distance range, then process outward. Any prime connecting to a seeded prime joins the virtual interior component.

6. **Parallel scheduling details:** Paper says 38 CPUs with task scheduling but no specifics. We use Rayon work-stealing, which is well-suited to variable-cost segments.
