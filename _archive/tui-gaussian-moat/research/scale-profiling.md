# Scale Profiling

## Metadata
- Date: 2026-02-27
- Commit: n/a (workspace snapshot without `.git` metadata)
- Machine: Apple M4 Pro, macOS 15.4.1
- Rust: `rustc 1.93.1 (01f6ddf75 2026-02-11)`
- Build Profile: `release`

## Pipeline Inputs
- Norm bounds profiled: `10^6, 10^7, 10^8, 10^9, 10^10, 2*10^10`
- BFS step sizes profiled: `2.0, 3.0, 3.5, 4.0, 4.3, 4.4721, 5.09, 5.099, 5.1, 5.2, 5.99`
- Mode: octant BFS with `OctantBitmap` (D4 symmetry)

## Build Validation
- `cargo build --release`: pass
- `cargo test` (non-ignored): pass

## Sieve + Generation Profiling

| Norm Bound | Rational Primes | Gaussian Primes (octant) | Sieve Time | Generate Time | Total |
| --- | ---: | ---: | ---: | ---: | ---: |
| `10^6` | 78,498 | 39,282 | ~1ms | ~20ms | ~21ms |
| `10^7` | 664,579 | 332,407 | ~4ms | ~195ms | ~200ms |
| `10^8` | 5,761,455 | 2,881,124 | ~24ms | ~1.82s | ~1.85s |
| `10^9` | 50,847,534 | 25,425,200 | ~273ms | ~18.2s | ~18.5s |
| `10^10` | 455,052,511 | 227,528,084 | ~3.6s | ~267s | ~271s (4.5 min) |
| `2*10^10` | ~870,000,000 | 441,108,479 | ~7s | ~530s | ~537s (9 min) |

## BFS Scale Results (Octant)

| k | k^2 | Norm Bound | Reachable (octant) | Max Norm | Levels | BFS Time | Trapped |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| 2.0 | 4 | `10^4` | 92 | see Gate 3 tests | - | instant | yes |
| 3.0 | 9 | `10^5` | 380 | see Gate 3 tests | - | instant | yes |
| 3.5 | 12.25 | `2*10^6` | 31,221 | ~1,049,297 | 536 | 13ms | yes |
| 4.0 | 16 | `10^8` | 347,638 | 18,598,609 | 2,822 | 200ms | yes |
| 4.3 | 18.49 | `10^10` | 2,386,129 | 115,548,637 | 5,342 | 1.9s | yes |
| 4.4721 | 19.999 | `10^10` | 2,386,129 | 115,548,637 | 5,342 | 1.9s | yes |
| 5.09 | 25.908 | `2*10^10` | 273,791,624 | 17,870,092,549 | 58,909 | 274s | yes |
| 5.099 | 25.999 | `2*10^10` | 273,791,624 | 17,870,092,549 | 58,909 | 277s | yes |
| 5.1 | 26.01 | `2*10^10` | 430,749,525 | 19,999,999,913 | - | - | no (hits boundary) |
| 5.2 | 27.04 | `2*10^10` | 430,749,525 | 19,999,999,913 | - | - | no (hits boundary) |
| 5.99 | 35.88 | `2*10^10` | 439,825,517 | 19,999,999,913 | - | - | no (hits boundary) |

## Notes
- Runtime is dominated by Gaussian prime generation (Cornacchia path) rather than rational sieving.
- A major connectivity transition appears at `sqrt(20)` and a second at `sqrt(26)`.
- The `sqrt(26)` threshold is reproducible at `2*10^10`; `sqrt(36)` is not reachable with the current whole-bitmap approach.
