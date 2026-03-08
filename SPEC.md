# Gaussian Moat Solver — Research Spec

This is a live research spec for the active Rust implementation.

It is intentionally more candid than polished. Some sections preserve design thinking in motion. The repo should be read as an experimental autonomous-math project, not as a finished claim that `sqrt(36)` has already been fully reproduced on the current line.

## Goal

Reproduce Tsuchimura's 2004 sqrt(36) result using band-region with arborescence union-find.
Three proven optimizations: cached base primes, Rayon parallel sieve, coarse-grid spatial index.

Target: ~800-1200 LOC. Six source files.

## Module Structure

```
src/
  main.rs          # CLI entry point (~40 LOC)
  lib.rs           # Public API, re-exports (~20 LOC)
  sieve.rs         # Segmented Eratosthenes + Cornacchia (~250 LOC)
  band.rs          # Band processor: spatial index, Bloom, eviction (~300 LOC)
  union_find.rs    # Array-based union-find (~80 LOC)
  offsets.rs       # Precomputed offset table (~80 LOC)
  runner.rs        # Upper-bound probe + orchestrator (~150 LOC)
```

## Data Flow

```
sieve.rs (parallel segments)
    |  yields (a: i32, b: i32, norm: u64) in ascending norm order
    |  first-octant only: a >= b >= 0
    v
runner.rs (orchestrator)
    |  feeds primes to band processor
    |  monitors origin component
    v
band.rs (band processor)
    |  inserts into spatial grid + Bloom
    |  scans neighbors via offset table
    |  unions via union_find
    |  evicts old primes monotonically
    v
union_find.rs (connectivity)
    |  path compression + union by rank
    |  tracks component sizes
    v
MoatResult { farthest_a, farthest_b, distance, component_size }
```

## Key Data Structures

### 1. Sieve State (`sieve.rs`)

```rust
pub struct PrimeStream {
    norm_bound: u64,
    segment_span: u64,          // default 262144 (1<<18), fits L1
    next_segment_lo: u64,
    base_primes: Vec<u64>,      // CACHED ONCE at construction
    small_prime_count: usize,   // base_primes with p <= segment_span
    buffer: BinaryHeap<Reverse<BufferedPrime>>,  // k-way merge
    exhausted: bool,
}

struct BufferedPrime {
    norm: u64,
    a: i32,
    b: i32,
}
```

- Base primes: `sqrt(norm_bound)` primes, ~28K for norm 6.4e15. Computed ONCE.
- Segment size: 262144 norms. At L1=32KB with bitvec, each sub-segment is 32K bits.
- L1 sub-segmentation: within each segment, sieve in blocks of 32768 norms.
- Large-prime bucketing: primes > segment_span tracked per-segment to avoid repeated scanning.
- Rayon: process PARALLEL_BATCH_SIZE (e.g., 64) segments in parallel, then k-way merge.
- Output: Iterator yielding (a, b, norm) in ascending norm. First-octant: a >= b >= 0.

Memory: ~3.5MB for base primes + ~32KB per segment + merge buffer.

### 2. Band Processor (`band.rs`)

```rust
pub struct BandProcessor {
    k_squared: u64,
    k: f64,                         // sqrt(k_squared)
    offsets: Vec<(i32, i32)>,       // full-plane D4-closed offsets
    even_offsets: Vec<(i32, i32)>,  // (da+db) % 2 == 0
    odd_offsets: Vec<(i32, i32)>,   // (da+db) % 2 == 1

    // Spatial index: coarse grid with cell_size = ceil(k)
    grid: FxHashMap<(i32, i32), SmallVec<[u32; 4]>>,
    cell_size: i32,

    // Bloom filter pre-check
    bloom: BloomFilter,

    // Node storage (SoA layout)
    node_a: Vec<i32>,
    node_b: Vec<i32>,
    node_norm: Vec<u64>,

    // Union-find
    uf: UnionFind,

    // Eviction
    evict_ptr: u32,
    bloom_rebuild_counter: u32,

    // Origin tracking
    origin_node: u32,
    origin_root: u32,
    farthest_a: i32,
    farthest_b: i32,
    farthest_dist_sq: u64,
    origin_component_size: u64,
    moat_threshold_norm: u64,

    // Upper-bound mode
    upper_bound: bool,
    boundary_norm: u64,        // boundary_distance^2
    boundary_plus_k: u64,      // (boundary_distance + k)^2
}
```

**Spatial index design:**
- Cell size = ceil(sqrt(k_squared)) = k. For k^2=36, cell_size=6.
- Key: (a / cell_size, b / cell_size). Value: SmallVec of node IDs.
- Neighbor lookup: check 3x3 grid cells around target cell = 9 cells, each with ~1-4 primes.
- Total lookups per prime: 9 * ~2 * num_offsets_in_range. Much cheaper than per-coordinate hashing.
- Eviction: iterate grid entries, remove node IDs below evict_ptr. Use retain on SmallVecs.

**Why not flat 2D array:** At distance 80M with cell_size=6, grid would need ~13M x 13M cells (just octant). Too large. The coarse grid FxHashMap has ~O(active_band_primes / 2) cells with SmallVec<[u32; 4]>. At band size ~13M primes, that's ~6.5M cells * 40 bytes = ~260MB. Acceptable.

**Actually -- let me reconsider.** The tui-gaussian-moat 5x win came from flat arrays within bounded strips. The band processor has a THIN annulus. At k^2=36 and distance D, the annulus has width ~k (about 6). So the active band extends from distance D-k to D. In first-octant coordinates, a ranges from 0 to D, b ranges from 0 to a. But the ANNULUS is thin -- primes are within norm range [(sqrt(N)-k)^2, N]. The key insight: we DON'T need to index the entire plane. We only need to find neighbors. The FxHashMap with coarse cells IS the right choice -- it gives us sparsity handling + bounded cell occupancy.

**Bloom filter:**
- 8MB (2^23 u64 words = 2^29 bits = ~537M bits).
- At band size ~13M, load factor ~2.4%. FPR ~0.001%.
- Kirsch-Mitzenmacher double hashing with FxHasher.
- Rebuild every 100K evictions.

**Parity filter:**
- Gaussian prime (a,b) has parity = (a+b) % 2. For norm > 2, parity is always odd (a+b is odd).
- Neighbor at offset (da,db): new parity = (a+da+b+db) % 2.
- If (da+db) is even, neighbor has same parity as prime -> always odd -> valid.
- If (da+db) is odd, neighbor has even parity -> NOT a Gaussian prime (for norm > 2).
- Therefore: ONLY use even-parity offsets for primes with norm > 2.
- This eliminates ~50% of offsets. For k^2=36: 112 total -> ~56 even-parity offsets.

**Eviction:**
- Band width: primes within norm range [(sqrt(N) - k)^2, N].
- At current norm N, evict primes with norm < (sqrt(N) - k)^2.
- Pointer-based: evict_ptr advances monotonically. O(1) amortized.
- After evicting, remove from spatial grid and Bloom.
- Bloom rebuilt every 100K evictions to maintain accuracy.

**Origin tracking:**
- Lower-bound mode: origin is prime (1,1) at norm 2. Track its component root.
- Upper-bound mode: virtual origin node. All primes with norm < (boundary_distance + k)^2
  are force-joined to origin (assume interior connected).
- Moat detection: when origin's root is evicted from band, moat found.
  Actually: when no new prime joins origin component for long enough that the
  trailing edge of the band passes beyond origin component's farthest point.
  Precisely: moat detected when current_norm > moat_threshold_norm.
  moat_threshold_norm = (sqrt(farthest_norm_in_component) + k)^2.

Memory estimate for band processor at k^2=36, steady state:
- Node arrays: 13M * (4+4+8) = ~208MB
- Union-find: 13M * (4+4+8) = ~208MB (parent, rank, size)
- Spatial grid: ~260MB
- Bloom: 8MB
- Total: ~684MB. Fits in M4 Pro's 36GB.

### 3. Union-Find (`union_find.rs`)

```rust
pub struct UnionFind {
    parent: Vec<u32>,
    rank: Vec<u8>,
    size: Vec<u64>,
    len: usize,
}
```

- Array-based, NOT concurrent/atomic (single-threaded band processor).
- Path compression (full path halving in find).
- Union by rank.
- Component size tracking.
- Pre-allocated to expected band size.

Why not concurrent: The band processor is single-threaded. Rayon is used only in the sieve.
The connectivity scan is inherently sequential (primes arrive in norm order, eviction is monotone).

### 4. Offset Table (`offsets.rs`)

```rust
pub fn compute_offsets(k_squared: u64) -> OffsetTable {
    // Generate all (da, db) with 0 < da^2 + db^2 < k_squared
    // D4-close: expand each to all 8 symmetry transforms
    // Deduplicate
    // Split by parity
}

pub struct OffsetTable {
    pub all: Vec<(i32, i32)>,       // D4-closed, deduped
    pub even: Vec<(i32, i32)>,      // (da+db) % 2 == 0
    pub odd: Vec<(i32, i32)>,       // (da+db) % 2 == 1
}
```

For k^2=36: 112 total offsets, ~56 even-parity (the only ones used for norm > 2).

D4 closure rules:
- Origin (0,0): skip (da^2+db^2 must be > 0)
- Axis (db=0, da!=0): 4 variants: (da,0), (-da,0), (0,da), (0,-da)
- Diagonal (da=db!=0): 4 variants: (da,da), (da,-da), (-da,da), (-da,-da)
- General (da!=db, both!=0): 8 variants: all sign+swap combinations

### 5. Runner (`runner.rs`)

```rust
pub struct ProbeResult {
    pub farthest_a: i32,
    pub farthest_b: i32,
    pub farthest_distance: f64,
    pub component_size: u64,
    pub primes_processed: u64,
    pub elapsed: Duration,
}

pub fn lower_bound_probe(k_squared: u64, norm_bound: u64) -> ProbeResult
pub fn upper_bound_probe(k_squared: u64, start_distance: u64, norm_bound: u64) -> ProbeResult
```

- Lower-bound: start from origin (1,1), process all primes up to norm_bound.
- Upper-bound: assume interior connected up to start_distance. Only check outer shell.
  Creates virtual origin, force-joins all primes with norm < (start_distance + k)^2.
- Progress: print every 1M primes: elapsed, throughput, band size, origin component size.

## Optimizations Summary

| # | Optimization | Where | Evidence Source | Expected Impact |
|---|-------------|-------|----------|----------------|
| 1 | Cache base primes | sieve.rs | prior archaeology and profiling | 2-50x sieve speedup |
| 2 | Rayon parallel sieve | sieve.rs | archived benchmark line | 2-3x sieve speedup |
| 3 | Coarse-grid spatial index | band.rs | archived flat-index experiments | 2-5x connectivity speedup |
| 4 | Bloom pre-check | band.rs | prior solver measurements | 2-3x connectivity |
| 5 | Parity filter | band.rs + offsets.rs | archived neighbor-scan experiments | ~2x connectivity |
| 6 | Norm-range pruning | band.rs | prior solver measurements | ~1.5x connectivity |
| 7 | First-octant storage | band.rs | 8x memory reduction | Memory |
| 8 | L1 sub-segmentation | sieve.rs | cache-locality measurements | ~1.3x sieve |
| 9 | Large-prime bucketing | sieve.rs | high-norm sieve benchmarks | Critical at scale |
| 10 | Monotone eviction | band.rs | O(1) amortized | Correctness + perf |

## Validation Targets (Tsuchimura 2004)

| k^2 | Farthest (a,b) | Distance | Component Size |
|-----|---------------|----------|----------------|
| 2 | (11, 4) | 11.705 | 14 |
| 4 | (42, 17) | 45.310 | 92 |
| 8 | (84, 41) | 93.472 | 380 |
| 10 | (976, 311) | 1024.352 | 31,221 |
| 16 | (3297, 2780) | 4312.610 | 347,638 |

Additional benchmark (not Tsuchimura but validated):
| k^2 | Prior time (gaussian-moat-solver) |
|-----|----------------------------------|
| 20 | 7.27s |
| 20 (target) | <2s |

## Performance Model

At k^2=36, upper-bound starting at distance 79M:
- Norm bound: ~6.4e15
- Primes to process: ~300M (estimate from prime counting function for Gaussian integers)
- Band size at steady state: ~13M primes (annulus width = 2*k*D / 8 for octant)

Sieve throughput target: >5M primes/sec (with Rayon + caching)
Connectivity throughput target: >1M primes/sec (with grid + Bloom + parity)

Estimated time: 300M / min(5M, 1M) = 300s = 5 minutes (connectivity-bound).
Target window: 5-15 minutes.

## Test Plan

1. Unit tests in each module:
   - sieve.rs: verify first 100 Gaussian primes match known sequence
   - offsets.rs: verify offset count for k^2=2,4,8,10,16,36
   - union_find.rs: basic find/union/size operations
   - band.rs: verify connectivity at k^2=2 (trivial case)

2. Integration tests:
   - Run lower_bound_probe for k^2=2,4,8,10 and verify Tsuchimura match
   - Run lower_bound_probe for k^2=16 and verify

3. Performance tests:
   - k^2=20 must complete in <2s
   - k^2=36 upper-bound probe must show >1M primes/sec throughput

## Numerical Safety

- Coordinates: i32. Max distance ~80M. i32 max = 2.1e9. Safe.
- Norms: u64. Max norm ~6.4e15. u64 max = 1.8e19. Safe.
- Offset squared distance: i32 * i32 -> i64. Max da,db = 5 for k^2=36. 25+25=50. Safe.
- Morton keys for Bloom: use FxHash on (a, b) directly. No overflow.
- sqrt computation: use f64. At 80M, f64 has 15 digits precision. sqrt(6.4e15) = 80M. Safe.

## Distance Convention

**CRITICAL**: Neighbor distance uses STRICT inequality: da^2 + db^2 < k^2.
This matches Tsuchimura's convention. The offset table uses strict < throughout.
Both offsets.rs and band.rs MUST use the same convention.
