---
date: 2026-02-27
engine: coordinator
status: complete
---

# Run 2 Audit: Compute Engine (Rust + Rayon, CPU only)

## Summary

All compute modules implemented and verified. 58 tests passing, zero clippy warnings,
all three verification gates satisfied. CPU performance is excellent on M4 Pro.

## Modules Implemented

| Module | File | LOC | Tests |
|--------|------|-----|-------|
| Segmented Sieve | `src/compute/rational_sieve.rs` | 120 | 7 unit |
| Cornacchia + Tonelli-Shanks | `src/compute/gaussian_gen.rs` | 170 | 7 unit |
| OctantBitmap (D4 symmetry) | `src/compute/bitmap.rs` | 100 | 6 unit |
| CPU BFS | `src/compute/bfs_cpu.rs` | 125 | 5 unit |
| Module wiring | `src/compute/mod.rs` | 4 | - |

Integration tests: 11 (verification_gates.rs) + 2 (moat_known_results.rs) + 5 (sieve_validation.rs)

## Mathematical Correctness Audit

### Tonelli-Shanks (gaussian_gen.rs)
- **p % 4 == 3 shortcut**: Correct. Uses n^((p+1)/4) mod p.
- **Main loop**: Standard implementation with Q*2^S factorization, non-residue search, iterative reduction.
- **Overflow**: All intermediate products via u128. Safe for p up to ~10^18.
- **Edge cases**: t=0 returns 0 (correct). t=1 returns r immediately (correct).
- **Verdict**: CORRECT.

### Cornacchia's Algorithm (gaussian_gen.rs)
- **Input validation**: Asserts p % 4 == 1 and p > 2.
- **sqrt(-1) mod p**: Computed as tonelli_shanks(p-1, p). Correct since -1 ≡ p-1 mod p.
- **Root selection**: Takes r > p/2 to ensure Euclidean descent starts from the correct branch.
- **Euclidean descent**: while r1 > floor(sqrt(p)), standard GCD-like reduction. Correct.
- **Verification**: Assert a^2 + b^2 = p using u128. Catches any numerical error.
- **sqrt(p) precision**: Uses f64 which has 53-bit mantissa. Safe for p < 2^53 (~9*10^15). Our max p is bounded by norm_bound (max ~10^10). SAFE.
- **b computation**: (b_sq as f64).sqrt() as u64 -- verified by the assertion. SAFE.
- **Verdict**: CORRECT for our operating range.

### OctantBitmap (bitmap.rs)
- **Triangular packing**: Index = a*(a+1)/2 + b, with capacity = (r+1)*(r+2)/2. Correct.
- **D4 canonicalization**: unsigned_abs both coords, swap so a >= b. This is the standard first-octant representative under the dihedral group D4. CORRECT.
- **count_all_quadrants**: Multiplicity 4 for axis (b=0) and diagonal (a=b), 8 otherwise. Matches D4 orbit sizes. CORRECT.
- **Verdict**: CORRECT.

### Gaussian Prime Generation (gaussian_gen.rs)
- **p=2 (ramified)**: Sets (1,1). Correct: 2 = -i(1+i)^2, prime factor is 1+i.
- **p ≡ 1 mod 4 (split)**: Sets only (a,b) with a >= b. Under D4, both a+bi and b+ai canonicalize to (a,b). Single entry is sufficient. CORRECT.
- **p ≡ 3 mod 4 (inert)**: Sets (p,0). Correct: p stays prime in Z[i].
- **Verdict**: CORRECT.

### CPU BFS (bfs_cpu.rs)
- **Offset precomputation**: All (dx,dy) with dx^2+dy^2 <= k^2, excluding origin. Uses integer comparison after casting k^2 to i64. CORRECT.
- **Starting point**: (1,1) representing 1+i with norm 2. Matches Python prototype. CORRECT.
- **Full-plane exploration**: BFS visits all four quadrants since offsets cover all signs. bitmap.is_prime handles symmetry correctly. CORRECT.
- **Visited set**: Dense bool array of size (2R+1)^2. O(1) lookup. Memory: 40MB at norm 10^7. Acceptable.
- **Trapped detection**: max_norm < 0.9 * norm_bound. Matches Python prototype. CORRECT.
- **Level-by-level BFS**: Standard approach using queue drain per level. CORRECT.
- **Verdict**: CORRECT.

### Integer Overflow Analysis
- `a*a + b*b` in gaussian.rs: max coord ~sqrt(10^10) = ~100K. Product ~10^10. u64 max ~1.8*10^19. SAFE.
- `nx*nx + ny*ny` in bfs: max coord ~sqrt(10^7) = ~3163. Product ~10^7. SAFE.
- `p*p` in sieve: max p = sqrt(10^7) ~3162. Product ~10^7. SAFE.
- Cornacchia: u128 used for verification. SAFE.
- Tonelli-Shanks: u128 via mod_mul. SAFE.

## Verification Gates

| Gate | Status | Detail |
|------|--------|--------|
| Gate 1: Prime counts | PASS | 16, 100, 668, 4928, 38404, 313752 all match |
| Gate 2: Zebengberg CSV | PASS | Cross-validated at norms 1K, 10K, 100K (forward + reverse) |
| Gate 3: BFS verification | PASS | k=2: 720 reachable, max_norm=2053 (trapped). k=3: 2996 reachable, max_norm=8737 (trapped) |
| Cargo test | PASS | 58 tests, 0 failures |
| Cargo clippy | PASS | Zero warnings |

## Performance Baseline (M4 Pro, release build)

### Sieve Performance
| Scale | Time |
|-------|------|
| sieve(10^5) | 55 us |
| sieve(10^6) | 269 us |
| sieve(10^7) | 2.68 ms |

### Generation Performance
| Scale | Time |
|-------|------|
| generate(10^5) | 1.8 ms |
| generate(10^6) | 18.4 ms |
| full_pipeline(10^6) | 18.6 ms |

### BFS Performance
| Config | Time |
|--------|------|
| k=2, norm 10^4 | 15.6 us |
| k=3, norm 10^5 | 159 us |
| k=3, norm 10^6 | 277 us |
| k=6, norm 10^6 | 88 ms |

### Comparison with Python
- Python BFS k=3, norm 10^5: 24 ms. Rust: 159 us. **~150x speedup**.
- Python BFS k=4, norm 5*10^7: 32s. Estimated Rust at same scale: <2s.
- The sieve dominates at large scales. generate_gaussian_primes is the bottleneck (sequential Cornacchia calls). Could parallelize with Rayon if needed.

### Analysis
- CPU is more than sufficient for scales up to norm 10^8. Metal/GPU not needed for core compute.
- The generation step (Cornacchia) dominates pipeline time. Sieve is fast thanks to Rayon parallelism.
- BFS is fast because frontier sizes are moderate even at large k. Memory is the constraint at extreme scales.
- For norm 10^10+, the visited array (dense bool) would need ~1GB. At that point, switch to HashMap or compressed bitmap.

## Recommendations for Run 3

1. **TUI integration**: Wire compute pipeline into the app state machine. Build bitmap on background thread, BFS on demand when user changes k.
2. **Progressive rendering**: Stream primes to the grid as they're generated, not all at once.
3. **Caching**: Implement SieveCache (currently stubbed) for persisting bitmap between runs.
4. **Rayon for Cornacchia**: The generate_gaussian_primes function is sequential. Easy win: parallelize over primes with par_iter.
5. **Memory optimization for extreme scales**: Replace dense visited array with bitvec (8x savings) or sparse structure.
