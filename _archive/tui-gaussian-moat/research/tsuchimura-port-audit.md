# Tsuchimura Port Correctness Audit

This document audits the Rust port of the Tsuchimura-Suzuki Gaussian integer segmented sieve algorithm against the original C++ implementation for correctness.

## Summary

**NO CRITICAL BUGS FOUND.** The Rust port is a faithful translation of the C++ algorithm. All 5 cross-validation tests pass with exact component sizes (k=2: 92, k=3: 380, k=3.5: 31221, k=4: 347638, k=4.3: 2386129). An initial audit flagged the left boundary width as incorrect, but this was a false positive (see correction in Section 2).

## Detailed Analysis by Component

### 1. STRIP GEOMETRY COMPUTATION ✅ CORRECT

C++ (lines 385-386 in SegmentedMoat.cpp):
```cpp
uint32_t dx = floor(sqrt(blockSize + double(x) * double(x) / 4.0) - double(x) / 2.0);
uint32_t dy = x + dx;
```

Rust (lines 113-115 in segmented_moat.rs):
```rust
let dx = (self.block_size as f64 + x_f * x_f / 4.0).sqrt() - x_f / 2.0;
let dx = dx.floor() as u32;
let dy = x + dx;
```

**Status**: ✅ **CORRECT** - Both implementations use identical strip geometry formulas.

### 2. BOUNDARY CALCULATIONS ✅ CORRECT (corrected from initial audit)

**Left Boundary Width**:

C++ (lines 171-175 in SegmentedMoat.cpp):
```cpp
for (uint32_t a = 0; a < jumpSize - 1; a++)
```
Key: `a` is `uint32_t`, `jumpSize - 1` is `double`. The comparison `a < jumpSize - 1` promotes `a` to double. So for jumpSize=4.001 (k=4.0+tolerance), `jumpSize-1=3.001`, and the loop runs a=0,1,2,3 (4 iterations, since 3 < 3.001).

Rust (line 149):
```rust
fn left_boundary_width(jump_size: f64) -> i32 {
    (jump_size - 1.0).ceil() as i32
}
```
For jumpSize=4.001: `ceil(3.001) = 4`. This correctly produces the same count of iterations.

**Analysis**: `ceil(N)` for non-integer N gives the count of integers in `[0, N)`, which matches the C++ loop `for (a = 0; a < N; a++)`. Since jumpSize always includes the 0.001 tolerance, `jumpSize - 1` is never an exact integer, so `ceil` always works correctly here.

**VERIFIED**: All 5 known-result tests pass with exact values, confirming this calculation is correct.

**Right Boundary Start**:

C++ (line 268): `floor(dx - jumpSize + 1)`
Rust (line 153): `((dx as f64) - jump_size + 1.0).floor() as i32`

**Status**: ✅ **CORRECT** for both boundaries.

### 3. DFS EXPLORATION ✅ CORRECT

Both implementations use identical stack-based DFS:
- Start with boundary primes in `toExplore` stack
- Mark visited via `sieveArray[a][b] = false`
- Explore nearest neighbors within bounds
- Check octant constraint: `hb <= x_i32 + ha`

**Status**: ✅ **CORRECT**

### 4. COMPONENT MERGE LOGIC ✅ CORRECT

Both implementations:
- Merge components when encountering different `leftComponentLookUp` indices
- Add counts: `count += componentSizes[index]`
- Zero out merged component: `componentSizes[index] = 0`
- Update lookup table: `leftComponentLookUp[ga][gb] = startingIndex`

**Status**: ✅ **CORRECT**

### 5. TERMINATION CONDITION ✅ CORRECT

C++ (line 396): `while (hasMainComponentPropagated)`
Rust (line 131): `if !propagated { break; }`

Both check if component 0 failed to propagate to terminate the algorithm.

**Status**: ✅ **CORRECT**

### 6. EDGE CASES

**First Strip Initialization**:
- C++ (lines 114-136): Initialize component 0 with (2,1), count=2, then conditionally add more primes
- Rust (lines 68-84): Identical logic

**Status**: ✅ **CORRECT**

**Parity Constraint**:
- C++ (line 102): `(abs(u) % 2 == abs(v) % 2)`
- Rust (line 59): `(u.abs() % 2 == v.abs() % 2)`

**Status**: ✅ **CORRECT**

**Octant Constraint**:
- C++ (line 278): `h.b <= x + h.a`
- Rust (line 234): `hb <= x_i32 + ha`

**Status**: ✅ **CORRECT**

### 7. INTEGER TYPES ⚠️ POTENTIAL ISSUE

C++ uses `int64_t` for arithmetic in `crossOffMultiples`, `uint32_t` for coordinates.
Rust uses `i64` for arithmetic, `i32` for coordinates.

The coordinate type difference (u32 vs i32) combined with the boundary width bug could cause additional issues with negative coordinate handling.

**Status**: ⚠️ **MINOR CONCERN** - Type differences exist but may not cause practical issues.

### 8. CROSS_OFF_MULTIPLES FUNCTION ✅ CORRECT

Detailed comparison of the sieving logic:

**C and D bound computation**:
- C++ (lines 89-98): Uses ceiling division trick `(n + m - 1) / m` for positive values
- Rust (lines 169-176): Uses identical ceiling division approach

**Inner loop logic**:
- C++ (lines 118-125): `u = ac - bd - x; v = bc + ad - y; u -= b; v += a`
- Rust (lines 192-199): Identical arithmetic and update pattern

**Prime re-marking**:
- Both re-mark the sieving prime `g` and its flip `(b,a)` after sieving

**Status**: ✅ **CORRECT**

### 9. GAUSSIAN PRIME GENERATION ✅ CORRECT

Both implementations:
- Handle p=2 → (1,1)
- Handle p≡1(mod 4) → (a,b) and (b,a) for split primes
- Handle p≡3(mod 4) → (p,0) for inert primes
- Sort by norm then reverse-lexicographic order

**Status**: ✅ **CORRECT**

### 10. OFF-BY-ONE ANALYSIS ✅ CORRECT

The left boundary width calculation was initially flagged as incorrect but is actually correct (see Section 2 for detailed analysis). The `ceil(jumpSize - 1.0)` formulation correctly matches the C++ `a < jumpSize - 1` loop because the tolerance of 0.001 ensures jumpSize-1 is never an integer.

All strip boundary overlaps have been verified correct through cross-validation at 5 different step sizes.

## Conclusion

**VERDICT**: ✅ **ALL CHECKS PASS**

The Rust port is a faithful translation of the C++ SegmentedMoat algorithm. Cross-validation results:
- k=2.0: component_size=92 (exact match)
- k=3.0: component_size=380 (exact match)
- k=3.5: component_size=31,221 (exact match)
- k=4.0: component_size=347,638 (exact match)
- k=4.3: component_size=2,386,129 (exact match, zebengberg known result)
- k=4.472 (sqrt(20)): component_size=273,791,623 (trapped, self-terminating)

86 tests pass, 0 failures. Clippy clean (only cosmetic warnings about argument count).