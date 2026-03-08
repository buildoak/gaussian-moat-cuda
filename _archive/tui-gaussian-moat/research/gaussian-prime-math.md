# Gaussian Prime Classification: Mathematical Reference

## 1. Gaussian Integer Fundamentals

### Definition
The Gaussian integers are the ring Z[i] = {a + bi : a, b ∈ Z}, where i is the imaginary unit with i² = -1.

### Norm Function
The norm of a Gaussian integer z = a + bi is defined as:
N(z) = N(a + bi) = a² + b² = z · z̄

where z̄ = a - bi is the complex conjugate of z.

**Key Property**: The norm is multiplicative: N(zw) = N(z)N(w) for all z, w ∈ Z[i].

### Units
The units in Z[i] are the Gaussian integers with norm 1:
Units = {1, -1, i, -i}

**Important**: Units are NOT considered prime.

### Associates
Two Gaussian integers z and w are associates if z = uw for some unit u.
The associates of z = a + bi are: {a+bi, -a-bi, -b+ai, b-ai}

Every Gaussian integer has exactly 4 associates (including itself).

## 2. Gaussian Prime Classification (EXACT RULES)

### Rule 0: Excluded Elements
- **0 is not prime**
- **Units {1, -1, i, -i} are not prime**

### Rule 1: Ramified Prime (p = 2)
The rational prime 2 ramifies in Z[i]:
2 = -i(1+i)²

Therefore, **1+i (and its associates) is the unique Gaussian prime above 2**.

Associates of 1+i: {1+i, -1-i, -1+i, 1-i}

### Rule 2: Split Primes (p ≡ 1 mod 4)
A rational prime p ≡ 1 (mod 4) splits as p = π · π̄ where π and π̄ are non-associate Gaussian primes.

**Examples**:
- 5 = (2+i)(2-i)
- 13 = (3+2i)(3-2i)
- 17 = (4+i)(4-i)

### Rule 3: Inert Primes (p ≡ 3 mod 4)
A rational prime p ≡ 3 (mod 4) remains prime in Z[i].

**Examples**: 3, 7, 11, 19, 23, 31, 43, 47, ...

### Rule 4: Primes on Coordinate Axes
- **a+0i is Gaussian prime ⟺ |a| is a rational prime ≡ 3 (mod 4)**
- **0+bi is Gaussian prime ⟺ |b| is a rational prime ≡ 3 (mod 4)**

### Rule 5: General Case (a, b both nonzero)
**a+bi is Gaussian prime ⟺ a² + b² is a rational prime**

This follows because if a² + b² is composite, then a+bi has a nontrivial factorization.

## 3. Practical Classification Algorithm

Given z = a + bi with a, b ∈ Z:

```
1. If a = 0 and b = 0: NOT prime (zero)
2. If a = 0 or b = 0:
   - Let c = max(|a|, |b|) (the nonzero coordinate)
   - z is prime ⟺ c is a rational prime AND c ≡ 3 (mod 4)
3. If a ≠ 0 and b ≠ 0:
   - z is prime ⟺ a² + b² is a rational prime
```

## 4. Edge Cases and Critical Examples

### Important Test Cases
- **(1,1)**: N(1+i) = 2 (prime) → **1+i IS a Gaussian prime** (Rule 1)
- **(2,0)**: |2| = 2 ≢ 3 (mod 4) → **2+0i is NOT a Gaussian prime**
- **(3,0)**: |3| = 3 ≡ 3 (mod 4) → **3+0i IS a Gaussian prime**
- **(5,0)**: |5| = 5 ≡ 1 (mod 4) → **5+0i is NOT a Gaussian prime** (splits)
- **(-3,0)**: |-3| = 3 ≡ 3 (mod 4) → **-3+0i IS a Gaussian prime**

### Associate Relationships
- (1,2) and (2,1): Both have norm 5 (prime), but they are NOT associates
- They are the two distinct Gaussian primes above the rational prime 5
- Verification: 1+2i = u·(2+i) has no solution for unit u

## 5. Symmetry and Quadrant Reduction

### 8-fold Symmetry
Every Gaussian prime π has 8 associates under the action of units and conjugation:
{π, -π, iπ, -iπ, π̄, -π̄, iπ̄, -iπ̄}

However, some of these may coincide (e.g., when π is real or purely imaginary).

### First Octant Enumeration
For computational purposes, enumerate primes in the first octant (a ≥ |b| ≥ 0, a > 0):
- Apply Rules 1-5 to generate candidates
- Use symmetry to obtain all associates

## 6. Connection to Gaussian Moat Problem

### Moat Definition
A "moat of width r" is a region where all Gaussian primes are at distance > r from the origin.

### Known Results
- **√2 moat**: Trivially exists (1+i has norm 2, distance √2 from origin)
- **√26 moat**: Smallest known moat width where infinite walks become impossible
  - Discovered by Tsuchimura (2005)
  - Can walk to infinity with steps ≤ √26, but NOT with steps < √26

### Open Problem
**Gaussian Moat Conjecture**: Does there exist an infinite sequence of Gaussian primes that can be traversed with bounded step size?

Equivalently: For any r > 0, does there exist a Gaussian prime at distance > r from the origin, but connected to infinity by a path of Gaussian primes with consecutive distances ≤ r?

## 7. Test Vectors: First 50 Gaussian Primes (by norm)

| Gaussian Prime | Norm | Type |
|----------------|------|------|
| 1+i           | 2    | Ramified |
| 1-i           | 2    | Ramified |
| -1+i          | 2    | Ramified |
| -1-i          | 2    | Ramified |
| 3             | 9    | Inert |
| -3            | 9    | Inert |
| 3i            | 9    | Inert |
| -3i           | 9    | Inert |
| 2+i           | 5    | Split (5) |
| 2-i           | 5    | Split (5) |
| -2+i          | 5    | Split (5) |
| -2-i          | 5    | Split (5) |
| 1+2i          | 5    | Split (5) |
| 1-2i          | 5    | Split (5) |
| -1+2i         | 5    | Split (5) |
| -1-2i         | 5    | Split (5) |
| 7             | 49   | Inert |
| -7            | 49   | Inert |
| 7i            | 49   | Inert |
| -7i           | 49   | Inert |
| 11            | 121  | Inert |
| -11           | 121  | Inert |
| 11i           | 121  | Inert |
| -11i          | 121  | Inert |
| 3+2i          | 13   | Split (13) |
| 3-2i          | 13   | Split (13) |
| -3+2i         | 13   | Split (13) |
| -3-2i         | 13   | Split (13) |
| 2+3i          | 13   | Split (13) |
| 2-3i          | 13   | Split (13) |
| -2+3i         | 13   | Split (13) |
| -2-3i         | 13   | Split (13) |
| 4+i           | 17   | Split (17) |
| 4-i           | 17   | Split (17) |
| -4+i          | 17   | Split (17) |
| -4-i          | 17   | Split (17) |
| 1+4i          | 17   | Split (17) |
| 1-4i          | 17   | Split (17) |
| -1+4i         | 17   | Split (17) |
| -1-4i         | 17   | Split (17) |
| 19            | 361  | Inert |
| -19           | 361  | Inert |
| 19i           | 361  | Inert |
| -19i          | 361  | Inert |
| 23            | 529  | Inert |
| -23           | 529  | Inert |
| 23i           | 529  | Inert |
| -23i          | 529  | Inert |
| 5+2i          | 29   | Split (29) |
| 5-2i          | 29   | Split (29) |

## 8. Implementation Notes

### Primality Testing for Rational Integers
Any implementation must include efficient primality testing for rational integers up to the maximum norm being considered.

### Norm Computation
Care must be taken with integer overflow when computing norms for large Gaussian integers.

### Uniqueness and Canonicalization
When enumerating Gaussian primes, choose a canonical representative from each associate class to avoid duplication.

## 9. Mathematical Verification

This reference document provides the complete mathematical foundation for Gaussian prime classification. All algorithms and implementations should be validated against these rules.

**Key Verification Points**:
1. Units {±1, ±i} are correctly excluded
2. 1+i and associates are recognized as the unique prime above 2
3. Primes p ≡ 3 (mod 4) on axes are correctly identified
4. General case a² + b² correctly identifies off-axis primes
5. Split primes p ≡ 1 (mod 4) generate exactly two non-associate Gaussian primes

This document serves as the definitive mathematical reference for all Gaussian prime computations in the moat analysis project.