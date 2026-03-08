# Gaussian Moat Python Solver — Implementation Plan

## Algorithm: Tsuchimura 2004 (METR 2004-13) — Faithful Reproduction

This implements Tsuchimura's **band-region algorithm** (Section 3.2), NOT the zebengberg
strip-DFS variant. The two are fundamentally different approaches.

### Tsuchimura's Algorithm (Section 3.2)

1. **Generate Gaussian primes in ascending norm order** via rational sieve + Cornacchia
2. **Maintain band region** B_n = {z in first octant : |x_n| - k <= |z| <= |x_n|}
3. **Components as arborescences** (directed trees, root = highest-norm element)
4. For each new prime x_{n+1}: find neighbors within distance k in band, merge components
5. **Evict** primes with |z| < |x_n| - k
6. **Terminate** when origin component's root is evicted (norm < current_norm - k)
7. Neighbor lookup via **hash table keyed on imaginary part b** (Tsuchimura's choice, Fig 5)

Key insight: 75% of compute is prime generation. Connectivity is cheap.

---

## Project Structure

```
gaussian-moat-python/
├── PLAN.md                  # This file
├── pyproject.toml           # Project metadata
├── requirements.txt         # Dependencies
├── setup_venv.sh           # Venv creation script
├── src/
│   ├── __init__.py
│   ├── math_utils.py       # Tonelli-Shanks, Cornacchia, modular arithmetic
│   ├── rational_sieve.py   # Segmented Eratosthenes for rational primes
│   ├── gaussian_gen.py     # Gaussian prime generator (norm-ordered stream)
│   ├── union_find.py       # Path-compression + union-by-rank
│   ├── band_processor.py   # Band region: neighbor lookup, merge, eviction
│   ├── runner.py           # Orchestrator: sieve -> band -> moat detection
│   └── cli.py              # CLI entry point
├── tests/
│   ├── __init__.py
│   ├── test_math_utils.py
│   ├── test_rational_sieve.py
│   ├── test_gaussian_gen.py
│   ├── test_union_find.py
│   ├── test_band_processor.py
│   └── test_runner.py      # End-to-end at small k values
├── scripts/
│   ├── profile_sqrt20.py   # cProfile + line_profiler at sqrt(20)
│   └── benchmark.py        # Timing comparison script
└── .gitignore
```

---

## Module Specifications

### 1. `math_utils.py` — Number Theory Primitives

- `tonelli_shanks(n, p)` -> x where x^2 = n mod p
- `cornacchia(p)` -> (a, b) where a^2 + b^2 = p, 0 < b < a
- `is_prime(n)` -> bool (Miller-Rabin, deterministic for n < 3.3e24)
- `isqrt(n)` -> integer square root

NumPy: Not needed here. These are per-prime operations.

### 2. `rational_sieve.py` — Segmented Sieve of Eratosthenes

- `simple_sieve(limit)` -> np.ndarray of primes up to limit
- `SegmentedSieve(limit)` — yields primes in segments
  - Segment size: ~sqrt(limit) or 2^18 (L1 cache friendly)
  - Yields primes as numpy int64 arrays per segment
  - **Cache base primes once** (lesson from Rust perf bug)

NumPy: YES — bitarray sieve, vectorized crossing-off.

### 3. `gaussian_gen.py` — Norm-Ordered Gaussian Prime Stream

- `GaussianPrimeStream(max_norm)` — iterator yielding (a, b, norm) tuples
  - For each rational prime p from sieve:
    - p = 2: yield (1, 1) with norm 2
    - p ≡ 1 mod 4: Cornacchia -> (a, b), yield (a, b) with norm p
    - p ≡ 3 mod 4: yield (p, 0) with norm p^2 (only if p^2 <= max_norm)
  - **Sort by norm**: primes from different rational primes interleave
  - Use a min-heap to merge: rational primes p≡1(mod 4) contribute at norm p,
    inert primes p≡3(mod 4) contribute at norm p^2
  - First octant only: 0 <= b <= a (except (1,1) where b = a)

NumPy: Partially — batch Cornacchia for segments of p≡1 primes.
heapq for merge (pure Python, sequential).

### 4. `union_find.py` — Arborescence / Disjoint Set Union

Tsuchimura uses arborescences (directed trees, root = highest-norm), but functionally
this is equivalent to union-find with the convention that the newer (higher-norm) element
becomes root on merge.

- `UnionFind(initial_capacity)`
  - `make_set(node_id)` -> creates singleton
  - `find(x)` -> root (with path compression)
  - `union(x, y, new_root)` -> merge, new_root becomes root
  - `get_root(x)` -> root without path compression
  - `component_size(x)` -> size of component containing x

Pure Python. Sequential by nature.

### 5. `band_processor.py` — Band Region Manager

Core data structure. Manages the band B_n and neighbor lookups.

- `BandProcessor(k_squared, k)`
  - `band: dict[int, list[tuple[int,int,int]]]` — hash table keyed on imaginary part b
    Maps b -> list of (a, b, node_id) for primes in band
  - `add_prime(a, b, norm, node_id)` — add to band, find & merge neighbors
  - `evict_below(min_norm)` — remove primes with norm < min_norm
  - `find_neighbors(a, b)` — find all primes within distance k
    - Scan b-k_int to b+k_int in hash table
    - For each candidate, check a^2+b^2 distance AND parity constraint
  - `get_neighbor_offsets(k_squared)` -> precomputed list of (da, db) offsets
    - |da|+|db| parity must match (both even or both odd)
    - da^2 + db^2 <= k^2 (strict < per Tsuchimura; actually <= per his code)

**Key design: sorted lists by real part `a` within each b-bucket, binary search for range.**
This avoids the HashMap collapse the Rust implementation hit at 64M entries.

### 6. `runner.py` — Orchestrator

- `MoatRunner(k_squared, max_norm=None, verbose=False)`
  - `run()` -> MoatResult(farthest_point, farthest_distance, component_size, trapped)
  - Loop:
    1. Get next Gaussian prime from stream
    2. Add to band processor (triggers neighbor search + merges)
    3. Evict primes below band threshold
    4. Check: is origin component's root outside band? -> trapped, return
    5. Optional: if max_norm reached, return current state

### 7. `cli.py` — Command Line Interface

```
python -m src.cli --k-squared 20 [--max-norm 1e10] [--verbose]
```

---

## Neighbor Offset Precomputation

For step size k (actually k^2 is the input), precompute all integer offsets (da, db) where:
- da^2 + db^2 <= k^2 (using strict < as in Tsuchimura's code with tolerance)
- (da, db) != (0, 0)
- |da| % 2 == |db| % 2 (parity constraint: Gaussian primes excluding 1+i have a+b odd)

But since we work in first octant, we need offsets that reach from one first-octant prime
to another. The full-plane offsets are needed because a neighbor might be in a different
octant — but we canonicalize to first octant. So:

For prime (a, b) in first octant, its 8 associates are (±a, ±b) and (±b, ±a).
A neighbor in the full plane at (a+da, b+db) might canonicalize to a different first-octant point.

**Simpler approach (Tsuchimura's):** Work in first octant only. For each prime (a,b) with
0 <= b <= a, check all (a+da, b+db) where da^2+db^2 <= k^2 AND 0 <= b+db <= a+da.
This covers all first-octant neighbors directly.

Actually, Tsuchimura generates ALL associates and checks if they're in the band. But for
memory efficiency, first octant is canonical. The neighbor search must account for this:
when searching around (a,b), check offsets that keep the result in first octant.

**Implementation:** Precompute offset table. At runtime, for each (a,b), iterate offsets,
filter to first octant, check band membership.

---

## Test Strategy

### Unit Tests
- `test_math_utils.py`: Tonelli-Shanks for known cases, Cornacchia for p=5,13,17,29,37,...
- `test_rational_sieve.py`: Compare against known prime counts (pi(10^6) = 78498, etc.)
- `test_gaussian_gen.py`: First N Gaussian primes match known sequence
- `test_union_find.py`: Standard DSU tests (merge, find, path compression)
- `test_band_processor.py`: Neighbor finding at small scales

### Integration Tests (test_runner.py)
Validate against Tsuchimura's published results:

| k       | k^2 | Farthest point    | |xi(k)|  | Component size |
|---------|-----|-------------------|---------:|---------------:|
| sqrt(1) | 1   | 2+i              |    2.236 |              2 |
| sqrt(2) | 2   | 11+4i            |   11.705 |             14 |
| sqrt(4) | 4   | 42+17i           |   45.310 |             92 |
| sqrt(8) | 8   | 84+41i           |   93.472 |            380 |
| sqrt(10)| 10  | 976+311i         | 1024.352 |         31,221 |
| sqrt(16)| 16  | 3297+2780i       | 4312.610 |        347,638 |
| sqrt(20)| 20  | 120510+57857i    |133679.065|    273,791,623 |

sqrt(20) is the primary benchmark target.

---

## Profiling Strategy

### cProfile (function-level)
```python
python -m cProfile -s cumtime scripts/profile_sqrt20.py
```

### line_profiler (line-level for hotspots)
Decorate hot functions with @profile, run:
```
kernprof -l -v scripts/profile_sqrt20.py
```

### Memory profiling
```
python -m memory_profiler scripts/profile_sqrt20.py
```

Expected hotspots:
1. Rational sieve (NumPy vectorized — should be fast)
2. Cornacchia decomposition (per-prime, Python overhead)
3. Neighbor search in band processor (inner loop)
4. Hash table operations (insert/evict)

---

## Benchmark Protocol

Run both Python and Rust at sqrt(20):
- Wall time (time.perf_counter)
- Peak memory (resource.getrusage or tracemalloc)
- Throughput: primes/sec for generation, merges/sec for connectivity
- Correct result verification (component_size == 273791623)

Rust reference: From experiment doc, sqrt(20) takes ~8min on 38 Pentium IIIs.
Our M4 Pro Rust implementation: estimated seconds (from k=4.472 data).

---

## Dependencies

```
numpy>=1.24
pytest>=7.0
line-profiler>=4.0
memory-profiler>=0.61
```

No PyTorch initially. If profiling shows sieve is bottleneck, consider:
- `cupy` for GPU-accelerated sieve
- `torch` for batch Cornacchia on GPU

But Tsuchimura found 75% of time is in prime generation, which is inherently sequential
(sieve segments feed Cornacchia). NumPy vectorization of the sieve itself is the main lever.

---

## Implementation Order (Parallelizable)

**Wave 1** (independent, parallel):
- [ ] Project scaffold (pyproject.toml, requirements.txt, setup_venv.sh, .gitignore)
- [ ] math_utils.py + tests
- [ ] rational_sieve.py + tests
- [ ] union_find.py + tests

**Wave 2** (depends on Wave 1):
- [ ] gaussian_gen.py + tests (needs math_utils + rational_sieve)
- [ ] band_processor.py + tests (needs union_find)

**Wave 3** (depends on Wave 2):
- [ ] runner.py + tests (needs gaussian_gen + band_processor)
- [ ] cli.py

**Wave 4** (depends on Wave 3):
- [ ] profile_sqrt20.py
- [ ] benchmark.py

---

## Key Design Decisions

1. **Tsuchimura's algorithm, not zebengberg's.** Band-region with arborescence UF,
   not vertical strips with DFS. This is what the paper describes.

2. **Hash table keyed on imaginary part b** for neighbor lookup (Tsuchimura's choice).
   Within each b-bucket: sorted by real part a, binary search for range queries.

3. **No HashMap for the band itself.** Use dict[int, list] where lists stay sorted.
   Eviction: mark-and-sweep or rebuild. This avoids the Rust HashMap collapse.

4. **Strict < for distance** (not <=). Tsuchimura's code adds 1e-3 tolerance.
   Since we work with integer k^2 and integer norms: dist^2 < k^2 means dist^2 <= k^2-1
   for integer points. We use strict integer comparison.

   Wait -- re-reading carefully: Tsuchimura says "distance less than or equal to k" in the
   problem definition (Section 1). But the zebengberg implementation uses strict <.
   The p(k) table in our experiment doc uses strict <.

   **Resolution:** Use <= for Tsuchimura fidelity. His Table (page 9) and Figure 8 use
   the same p(k) values we'd get with <=. The tolerance in zebengberg (+1e-3) is to
   handle floating point; with integer k^2 comparison, da^2+db^2 <= k^2 is exact.

5. **First octant canonical form.** Store (a, b) with 0 <= b <= a. Generate only in
   first octant. Neighbor search uses full offset table but filters to first octant.

6. **Parity optimization.** For norm > 2, Gaussian primes a+bi have a+b odd.
   So valid offsets (da, db) must have da+db even (same parity for both coordinates).
   This halves the offset table.
