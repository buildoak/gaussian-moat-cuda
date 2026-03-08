---
date: 2026-02-27
engine: codex
status: complete
---

# Tsuchimura Port Specification (Rust-Ready)

This document is derived from a full read of:

- `vendor/gaussian-integer-sieve/src/SegmentedMoat.cpp`
- `vendor/gaussian-integer-sieve/src/BlockSieve.cpp`
- `vendor/gaussian-integer-sieve/src/OctantMoat.cpp`
- `vendor/gaussian-integer-sieve/src/VerticalMoat.cpp`
- `vendor/gaussian-integer-sieve/src/gintmoat.cpp`
- `vendor/gaussian-integer-sieve/src/BaseSieve.cpp`
- `vendor/gaussian-integer-sieve/src/OctantSieve.cpp`
- `vendor/gaussian-integer-sieve/src/BlockDonutSieve.cpp`
- `vendor/gaussian-integer-sieve/src/OctantDonutSieve.cpp`
- `vendor/gaussian-integer-sieve/src/SectorSieve.cpp`
- `vendor/gaussian-integer-sieve/include/BaseSieve.hpp`
- `vendor/gaussian-integer-sieve/include/BlockSieve.hpp`
- `vendor/gaussian-integer-sieve/include/BlockDonutSieve.hpp`
- `vendor/gaussian-integer-sieve/include/Moat.hpp`
- `vendor/gaussian-integer-sieve/include/OctantSieve.hpp`
- `vendor/gaussian-integer-sieve/include/OctantDonutSieve.hpp`
- `vendor/gaussian-integer-sieve/include/SectorSieve.hpp`
- `vendor/gaussian-integer-sieve/README.md`

The goal is faithful behavioral porting, not cleanup.

## 1. Type System, Coordinates, and Inheritance

### 1.1 Core number type

```rust
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
struct Gint {
    a: i32, // real part
    b: i32, // imaginary part
}
```

Methods/ops:

- `norm() -> u64`: `a*a + b*b` in `u64`.
- `arg() -> f64`: `atan2(b, a)`.
- `flip() -> Gint`: `(b, a)`.
- `as_pair() -> (i32, i32)`.
- `+` operator.
- custom sort order (`operator<`):
  - primary key: increasing norm;
  - tie-break: larger `a` is considered smaller (`a` descending).

Size: 8 bytes (two `i32` fields, no virtual dispatch, no pointers).

### 1.2 Coordinate systems

Global complex-plane point is `(A, B)` for `A + Bi`.

For block-based classes (`BlockSieve`, `BlockDonutSieve`, `VerticalMoat`, `SegmentedMoat`):

- Block origin parameters: `(x, y)` in global coordinates.
- Local sieve indices `(a, b)` or `(u, v)` map to:
  - `A = x + a`
  - `B = y + b`
- `BlockSieve`/`BlockDonutSieve` rectangular index domain:
  - `0 <= a < dx`
  - `0 <= b < dy`
  - equivalent global domain:
    - `x <= A < x + dx`
    - `y <= B < y + dy`

For `SegmentedMoat`, `y` is always `0`, so local/global mapping is:

- `A = x + a_local`
- `B = b_local`

First-octant filter inside `SegmentedMoat` exploration:

- local condition: `h.b <= x + h.a`
- equivalent global condition: `B <= A`.

### 1.3 Inheritance hierarchy

```text
SieveBase (abstract)
  └── SieveTemplate<T> (template)
        ├── OctantSieve          (T = bool)
        ├── SectorSieve          (T = bool)
        ├── BlockSieve           (T = bool)
        │     ├── VerticalMoat
        │     └── SegmentedMoat
        ├── OctantDonutSieve     (T = uint32_t)
        └── BlockDonutSieve      (T = uint32_t)

OctantMoat is standalone (contains an OctantSieve result).
```

`BlockSieve` relationship to `BaseSieve`:

- `BlockSieve : SieveTemplate<bool> : SieveBase`.
- `BlockSieve` provides block geometry-specific overrides of abstract virtual methods:
  - `setSmallPrimes`
  - `setSieveArray`
  - `crossOffMultiples`
  - `setBigPrimes`
  - `getCountBigPrimes`
- `VerticalMoat` and `SegmentedMoat` then reuse `BlockSieve` implementation and call inherited `setSmallPrimesFromReference`, `setSieveArray`, `sieve`.

## 2. Shared Utilities and Memory Model

### 2.1 Utility functions

```rust
fn isqrt(n: u64) -> u32 {
    // Newton iteration
}

fn mod_pos(k: i64, m: u32) -> u32 {
    // positive remainder in [0, m)
}
```

### 2.2 Memory management rules

- All storage is RAII via `std::vector` (port to `Vec`/`Vec<Vec<_>>`).
- No manual `new/delete` or explicit frees.
- Local vectors are freed when method returns.
- Static vectors in moat classes persist for process lifetime:
  - `SegmentedMoat::{sievingPrimes, nearestNeighbors, leftBoundary, componentSizes}`
  - `VerticalMoat::{sievingPrimes, nearestNeighbors}`

### 2.3 Sieve array storage

- `SieveTemplate<bool>`: `vector<vector<bool>>` bit-packed (proxy bit semantics).
- `SieveTemplate<uint32_t>`: `vector<vector<uint32_t>>`; each `u32` stores 32 donut residues.

Approx memory estimation formulas used by code:

- Bool case:
  - `sizeof(sieveArray) + sum(sizeof(column) + column.capacity()/8)`
- `u32` case:
  - `sizeof(sieveArray) + sum(sizeof(column) + column.capacity()*4)`

## 3. Base Classes

## 3.1 `SieveBase`

```rust
struct SieveBase {
    max_norm: u64,
    progress: f64,
    total_progress: f64,
    discrete_progress: u32,
    verbose: bool,
    small_primes: Vec<Gint>,
    big_primes: Vec<Gint>,
}
```

Constructor:

- `progress = 0.0`
- `total_progress = ln(ln(max_norm)) - ln(2.0)` (progress bar heuristic)
- `discrete_progress = 0`

Algorithm methods:

- `run()`:
  1. `setSmallPrimes()`
  2. `setSieveArray()`
  3. `sieve()`
- `sieve()`:
  - for each `g in small_primes`: `crossOffMultiples(g)`.
- `getBigPrimes(sort=true)`:
  1. `setBigPrimes()`
  2. optional sort by `operator<`.
  3. return copy.

Progress bar update:

- `progress += 1.0 / g.norm()`
- bar position:
  - `barPos = floor(80.0 * progress / total_progress)`

## 3.2 `SieveTemplate<T>`

```rust
struct SieveTemplate<T> {
    base: SieveBase,
    sieve_array: Vec<Vec<T>>,
}
```

Specialized helpers:

- `printSieveArrayInfo` (bool and `u32` variants)
- `printSieveArray` (ASCII map for bool, hex words for `u32`)
- `getSieveArrayValue(u,v)` bounds-checked read
- `getSieveArray()` returns deep copy

## 4. Prime Sieves

## 4.1 `OctantSieve`

```rust
struct OctantSieve {
    core: SieveTemplate<bool>,
    x: u64, // equals max_norm
}
```

### Geometry

Domain is first octant disk:

- `a >= 0`
- `b >= 0`
- `b <= a`
- `a^2 + b^2 <= x`

Column layout (`sieve_array[a][b]`):

- `a` from `0..=isqrt(x)`.
- `height(a)`:
  - let `intersection = isqrt(x/2)`.
  - if `a <= intersection`: `height = a + 1`
  - else: `height = isqrt(x - a*a) + 1`

### Small-prime generation (self-seeded Eratosthenes style)

1. Add `1+i` manually.
2. Build temp candidates:
   - `intersection = isqrt(isqrt(max_norm)/2)`
   - loop `a = 2..=isqrt(isqrt(max_norm))`
   - `bUpper = a-1` if `a <= intersection` else `isqrt(isqrt(max_norm) - a*a)`
   - push `(a,b)` for `b=0..=bUpper`.
3. Sort temp by `Gint` comparator.
4. For each `g` in sorted temp:
   - push `g`
   - if `g.b != 0`, push `g.flip()`

### Crossing off multiples

Early-abort rule:

- If `g` is already crossed off in octant index (`[max(a,b)][min(a,b)]`), return.

For each cofactor `c + di`:

- `c` loop: `1..=isqrt(max_norm / g.norm())`
- For each `c`:
  - `intersection = isqrt(max_norm / (2*g.norm()))`
  - `dUpper = c` if `c <= intersection`, else `isqrt(max_norm/g.norm() - c*c)`
  - Initialize:
    - `u = c*g.a`
    - `v = c*g.b`
  - `d` loop from `0..=dUpper`:
    - map `(u,v)` by units/conjugation into octant index:
      - if `u > 0` and `u >= v` => mark `[u][v]=false`
      - if `u > 0` and `u < v`  => mark `[v][u]=false`
      - if `u <= 0` and `v >= -u` => mark `[v][-u]=false`
      - else => mark `[-u][v]=false`
    - update along `d`:
      - `u -= g.b`
      - `v += g.a`

After loop, unmark prime itself:

- if `g.a > g.b`: `[g.a][g.b]=true`
- else `[g.b][g.a]=true`

### Big-prime extraction

- Add `(1,1)` if `max_norm >= 2`.
- For `a = 2..=isqrt(max_norm)`:
  - `intersection = isqrt(max_norm/2)`
  - `bUpper = a-1` if `a <= intersection` else `isqrt(max_norm - a*a)`
  - for `b=0..=bUpper`, if `sieve[a][b]`:
    - push `(a,b)`
    - if `b != 0`, push `(b,a)`

Count variant multiplies by `4` (all quadrants).

Memory:

- O(number of octant lattice points under disk) bits.

## 4.2 `BlockSieve`

```rust
struct BlockSieve {
    core: SieveTemplate<bool>,
    x: u32, y: u32, dx: u32, dy: u32,
}
```

### Geometry

Rectangle in global plane:

- `A in [x, x+dx)`
- `B in [y, y+dy)`

Local index map:

- `A = x + a`, `a in [0,dx)`
- `B = y + b`, `b in [0,dy)`
- `sieve[a][b]` stores primality state of `A + Bi`.

### Max norm used for small-prime bound

- `max_norm = (x+dx-1)^2 + (y+dy-1)^2`.

### `setSmallPrimes`

- Instantiate `OctantSieve(isqrt(max_norm), false)`, run, copy its big primes.

### `setSieveArray`

- Allocate `dx` columns, each length `dy`, all `true`.
- If block contains `1+0i`, mark false.
- If block contains `0+1i`, mark false.

### `crossOffMultiples(g = a+bi)`

Solve block-intersection constraints for `c,d` where `(a+bi)(c+di)` lies in rectangle.

Given:

- `u = ac - bd`
- `v = bc + ad`
- require:
  - `x <= u <= x+dx-1`
  - `y <= v <= y+dy-1`

`c` bounds:

- If `b != 0`:
  - `c_min = ceil((a*x + b*y)/N)` implemented as `(a*x + b*y + N - 1)/N`
  - `c_max = floor((a*(x+dx-1) + b*(y+dy-1))/N)`
- If `b == 0`:
  - `c_min = ceil(x/a)` as `(x+a-1)/a`
  - `c_max = floor((x+dx-1)/a)`

For each `c`, `d` bounds:

- If `b != 0`:
  - `d_min = ceil(max((a*c - x - dx + 1)/b, (y - b*c)/a))`
  - `d_max = floor(min((a*c - x)/b, (y + dy - 1 - b*c)/a))`
- If `b == 0`:
  - `d_min = ceil(y/a)` as `(y+a-1)/a`
  - `d_max = floor((y+dy-1)/a)`

Mark loop:

- initialize local indices at `d_min`:
  - `u_local = a*c - b*d - x`
  - `v_local = b*c + a*d - y`
- for `d` from `d_min..=d_max`:
  - `sieve[u_local][v_local] = false`
  - `u_local -= b`
  - `v_local += a`

Then re-enable `g` and `g.flip()` if they lie inside rectangle.

### Big-prime extraction/count

- Scan all local indices; `true` entries map back to `(a+x, b+y)`.

Memory:

- Boolean matrix of exact shape `dx * dy` bits (+ vector overhead).

## 4.3 `SectorSieve`

```rust
struct SectorSieve {
    core: SieveTemplate<bool>,
    x: u64,
    alpha: f64, // long double in C++
    beta: f64,  // long double in C++
    tolerance: f64, // 1e-10
    height_shifts: Vec<i32>,
}
```

### Geometry

Sector:

- norm: `A^2 + B^2 <= x`
- angle: `alpha <= arg(A+Bi) < beta`
- constructor enforces `0 <= alpha` and `beta <= pi/2`, swaps if out of order.

Storage map:

- For each column `a`, local row index is shifted:
  - `local_b = B - floor(tan(alpha)*a)` (implemented with ceil-based `heightShifts`).

### `setSieveArray`

1. seed `heightShifts[0]=1`, `sieve[0]=[false]`.
2. For each `a = 1..=isqrt(x / (1 + tan(alpha)^2))`:
   - `height_shifts[a] = ceil(tan(alpha)*a - tolerance)`
   - `intersection = isqrt(x / (1 + tan(beta)^2))`
   - if `a <= intersection`:
     - `height = floor(tan(beta)*a + tolerance) - height_shifts[a] + 1`
   - else:
     - `height = isqrt(x - a*a) - height_shifts[a] + 1`
   - allocate column of `height` trues.
3. if `alpha == 0`, mark `sieve[1][0]=false` (cross off 1).

### `crossOffMultiples(g)`

Mini-sector in cofactor coordinates:

- `intersectionc1 = isqrt(x / (N*(1 + tan(beta-arg(g))^2)))`
- `intersectionc2 = isqrt(x / (N*(1 + tan(alpha-arg(g))^2)))`
- `cUpper = max(max(intersectionc1, intersectionc2), isqrt(x/N))`

Loop:

- `for c in 1..=cUpper`:
  - `d_min = ceil(max(tan(alpha-arg(g))*c - tol, -sqrt(x/N - c*c)))`
  - `d_max = floor(min(tan(beta-arg(g))*c - tol,  sqrt(x/N - c*c)))`
  - init:
    - `u = g.a*c - g.b*d`
    - `v = g.b*c + g.a*d`
  - for `d_min..=d_max`:
    - mark `sieve[u][v - height_shifts[u]] = false`
    - step:
      - `u -= g.b`
      - `v += g.a`

Re-enable `g` if it lies inside sector:

- condition: `arg(g) in [alpha,beta)` and `norm(g) <= x`
- action: `sieve[g.a][g.b - tan(alpha)*g.a] = true` (floating-to-int truncation behavior).

Memory:

- Ragged bool columns sized to sector wedge.

## 4.4 Donut data (shared by OctantDonutSieve and BlockDonutSieve)

Each instance stores fixed arrays:

- `dStart[10]` (`OctantDonutSieve` only)
- `gapDonut[10][10]` of small jumps
- `bitDonut[10][10]` maps residue class to bit index `0..31` (`99` means invalid residue)
- `realPartDecompress[32]`
- `imagPartDecompress[32]`

These implement sieve over residues in `Z[i]/10Z[i]` that are coprime to `1+i`, `1+2i`, `2+i`.

Compressed storage:

- one `u32` per `10x10` block, each bit = one valid residue class.

Exact constants:

```rust
// OctantDonutSieve only
const D_START: [u32; 10] = [1, 0, 3, 0, 1, 2, 1, 0, 3, 0];

// OctantDonutSieve type: [[u32; 10]; 10]
// BlockDonutSieve type: [[i32; 10]; 10]
const GAP_DONUT: [[i32; 10]; 10] = [
    [0, 2, 0, 4, 0, 0, 0, 2, 0, 2],
    [4, 0, 0, 0, 2, 0, 4, 0, 0, 0],
    [0, 0, 0, 2, 0, 2, 0, 6, 0, 0],
    [2, 0, 6, 0, 0, 0, 0, 0, 2, 0],
    [0, 4, 0, 0, 0, 4, 0, 0, 0, 2],
    [0, 0, 2, 0, 2, 0, 2, 0, 4, 0],
    [0, 4, 0, 0, 0, 4, 0, 0, 0, 2],
    [2, 0, 6, 0, 0, 0, 0, 0, 2, 0],
    [0, 0, 0, 2, 0, 2, 0, 6, 0, 0],
    [4, 0, 0, 0, 2, 0, 4, 0, 0, 0],
];

const BIT_DONUT: [[u8; 10]; 10] = [
    [99, 0, 99, 1, 99, 99, 99, 2, 99, 3],
    [4, 99, 99, 99, 5, 99, 6, 99, 99, 99],
    [99, 99, 99, 7, 99, 8, 99, 9, 99, 99],
    [10, 99, 11, 99, 99, 99, 99, 99, 12, 99],
    [99, 13, 99, 99, 99, 14, 99, 99, 99, 15],
    [99, 99, 16, 99, 17, 99, 18, 99, 19, 99],
    [99, 20, 99, 99, 99, 21, 99, 99, 99, 22],
    [23, 99, 24, 99, 99, 99, 99, 99, 25, 99],
    [99, 99, 99, 26, 99, 27, 99, 28, 99, 99],
    [29, 99, 99, 99, 30, 99, 31, 99, 99, 99],
];

const REAL_DECOMPRESS: [i32; 32] = [
    0, 0, 0, 0, 1, 1, 1, 2,
    2, 2, 3, 3, 3, 4, 4, 4,
    5, 5, 5, 5, 6, 6, 6, 7,
    7, 7, 8, 8, 8, 9, 9, 9,
];

const IMAG_DECOMPRESS: [i32; 32] = [
    1, 3, 7, 9, 0, 4, 6, 3,
    5, 7, 0, 2, 8, 1, 5, 9,
    2, 4, 6, 8, 1, 5, 9, 0,
    2, 8, 3, 5, 7, 0, 4, 6,
];
```

## 4.5 `OctantDonutSieve`

```rust
struct OctantDonutSieve {
    core: SieveTemplate<u32>,
    x: u64,
    d_start: [u32; 10],
    gap_donut: [[u32; 10]; 10],
    bit_donut: [[u8; 10]; 10],
    real_decompress: [i32; 32],
    imag_decompress: [i32; 32],
}
```

### Geometry and storage

- Same octant disk target as `OctantSieve`, but compressed.
- `sieve[a_block][b_block]` stores residues in
  - `A in [10*a_block, 10*a_block+9]`
  - `B in [10*b_block, 10*b_block+9]`.

`setSieveArray`:

- for `a_block = 0..=isqrt(x)/10`:
  - `intersection = isqrt(x/200)`
  - `height_blocks = a_block+1` if `a_block <= intersection`, else `isqrt(x/100 - a_block*a_block)+1`
  - initialize with `0xFFFF_FFFF`.
- clear bits for `(1,0)` and `(0,1)`.

### Small-prime source

- Calls `OctantSieve(isqrt(max_norm), false)` and copies big primes.

### `crossOffMultiples(g)`

- Skip if `g.norm() <= 5` (donut-base primes handled manually).
- Loop `c = 0..=isqrt(x/N)`.
- initialize `d = dStart[c % 10]`.
- initialize `u = c*g.a - d*g.b`, `v = c*g.b + d*g.a`.
- `intersection = isqrt(x / (2*N))`
- `dBound = c` if `c <= intersection` else `isqrt(x/N - c*c)`.
- while `d <= dBound`:
  - map by units/conjugation into octant position and `setFalse`.
  - `jump = gapDonut[c%10][d%10]`
  - `d += jump`
  - `u -= jump*g.b`
  - `v += jump*g.a`
- restore prime bit (`setTrue`) at ordered pair `(max(g.a,g.b), min(g.a,g.b))`.

### Big-prime extraction

1. manually add `(1,1), (2,1), (1,2)`.
2. For each block index:
   - `a_block = 0..=isqrt(x)/10`
   - `intersection = isqrt(x/20)` (exact code formula)
   - `bBound = a_block` if `a_block <= intersection`, else `isqrt(x/100 - a_block*a_block)`
3. For each word and each bit set inside `b_block in 0..=bBound`:
   - reconstruct:
     - `A = 10*a_block + real_decompress[bit]`
     - `B = 10*b_block + imag_decompress[bit]`
   - keep iff:
     - `A^2 + B^2 <= x`
     - `A != 0`
     - `A > B`
   - push `(A,B)` and also `(B,A)` if `B != 0`.

Count method mirrors this and multiplies by `4`.

Memory:

- approx `octant_area / 100` `u32` words plus vector overhead.

## 4.6 `BlockDonutSieve`

```rust
struct BlockDonutSieve {
    core: SieveTemplate<u32>,
    x: u32, y: u32, dx: u32, dy: u32,
    gap_donut: [[i32; 10]; 10],
    bit_donut: [[u8; 10]; 10],
    real_decompress: [i32; 32],
    imag_decompress: [i32; 32],
}
```

### Preconditions and geometry

- Requires all of `x,y,dx,dy` multiples of 10.
- Global rectangle same as `BlockSieve`, but compressed into `(dx/10) x (dy/10)` words.

### Small-prime source

- Calls `OctantDonutSieve(isqrt(max_norm), false)` and copies big primes.

### `setSieveArray`

- allocate `dx/10` columns each of length `dy/10`, all words `0xFFFF_FFFF`.
- if `(x,y) == (0,0)`, clear `1` and `i` via `setFalse(1,0)` and `setFalse(0,1)`.

### `crossOffMultiples(g)`

Same rectangle math as `BlockSieve`, with donut stepping in `d`:

1. skip `g.norm() <= 5`.
2. compute `c_min, c_max` exactly as in `BlockSieve`.
3. for each `c`, compute `d_min, d_max` exactly as in `BlockSieve`.
4. enforce cofactor coprime-to-10:
   - `jump = gapDonut[c % 10][mod_pos(d,10)]`
   - while `jump == 0`: `d += 1`, recompute jump.
5. init local:
   - `u = a*c - b*d - x`
   - `v = b*c + a*d - y`
6. while `d <= d_max`:
   - `setFalse(u,v)`
   - `jump = gapDonut[c%10][mod_pos(d,10)]`
   - `d += jump`
   - `u -= jump*b`
   - `v += jump*a`
7. restore `g` and `g.flip()` if inside rectangle.

### Big-prime extraction

- If `(x < 10 && y < 10)`, prepend `(1,1), (2,1), (1,2)`.
- Decode all set bits to global:
  - `A = x + 10*a_block + real_decompress[bit]`
  - `B = y + 10*b_block + imag_decompress[bit]`
- push all decoded points; no disk/sector filter.

Count method counts set bits (+3 only when `(x,y)==(0,0)`).

Memory:

- exactly `(dx/10)*(dy/10)` words.

## 5. Moat and Component Exploration

## 5.1 Shared nearest-neighbor graph rule

Neighbor offsets are generated by:

- `u` loop: `-int(jumpSize)` to `< jumpSize`
- `v` loop: `-int(jumpSize)` to `< jumpSize`
- keep `(u,v)` iff:
  - `u*u + v*v <= jumpSize*jumpSize`
  - `(u,v) != (0,0)`
  - `abs(u)%2 == abs(v)%2`

Traversal uses DFS stack (`Vec`/`vector` with `pop_back`), not BFS.

The parity rule intentionally excludes transitions to `1+i`; classes that need origin-component correctness seed `1+i` manually.

## 5.2 `OctantMoat`

```rust
struct OctantMoat {
    jump_size: f64,
    norm_bound: u64,
    verbose: bool,
    sieve_array: Vec<Vec<bool>>,
    nearest_neighbors: Vec<Gint>,
    current_component: Vec<Gint>,
    all_components: Vec<Vec<Gint>>,
}
```

Construction:

1. `jump_size += 1e-3` tolerance.
2. Require `jump_size <= 5`, else abort.
3. If `norm_bound == 0`, choose preset bound by `jump_size` bucket.
4. Build `OctantSieve(norm_bound)`, run, copy sieve array.
5. Build nearest-neighbor offset list.

`exploreComponent(a,b)` DFS:

- If start != origin:
  - require prime/visited check by caller; push start; mark visited false.
  - special case if start is `(1,1)`: also seed `(2,1)`.
- If start == origin `(0,0)`:
  - if `jump_size > sqrt(2)` seed component with `(1,1)` and `(2,1)`, push `(2,1)`, mark both false.
- DFS:
  - pop `p`
  - for each offset `q`, let `g = p+q`
  - if `g.norm() <= norm_bound` and `g` in octant and `sieve[g.a][g.b]==true`:
    - append, mark false, push.
  - else if `g.norm() > norm_bound` and start was origin: abort (failed to find moat within bound).

Component identity / origin:

- Origin component is explicitly exploration starting at `(0,0)`.
- Returned size includes manually seeded `1+i` and `2+i` when reachable.

Frontier representation:

- DFS stack `toExplore: Vec<Gint>`.

Termination:

- DFS ends when stack empty.
- Whole mode may abort if origin exploration crosses beyond `norm_bound`.

Memory:

- Full octant sieve retained in memory plus DFS vectors.

## 5.3 `VerticalMoat`

```rust
struct VerticalMoat /* extends BlockSieve */ {
    // static/shared
    static verbose: bool;
    static jump_size: f64;
    static real_part: u32;
    static block_size: i32;
    static dx: i32;
    static dy: i32;
    static sieving_primes_norm_bound: u64;
    static sieving_primes: Vec<Gint>;
    static nearest_neighbors: Vec<Gint>;

    // per instance
    x: u32,
    y: u32,
    upper_wall_y_punch: i32,
    count_visited: u64,
    farthest_right: u32,
}
```

### Precomputation sharing

`setStatics(realPart, jumpSize, verbose)`:

- sets static geometry defaults:
  - `block_size = 10^7`
  - `dx = 1000`
  - `dy = block_size / dx`
- `sieving_primes_norm_bound = 1.2 * (sqrt(2)*realPart + dx*dy)` (cast to `u64`).
- builds static nearest-neighbor list.
- precomputes static `sieving_primes` using `OctantDonutSieve(sieving_primes_norm_bound)`.

This prime table is reused by all `VerticalMoat` blocks.

### Block geometry and strip stepping

Each block is rectangle:

- global: `[x, x+dx) x [y, y+dy)`
- local: `a in [0,dx)`, `b in [0,dy)`.

Algorithm alternates:

1. Left-wall exploration (width `jumpSize` columns).
2. If no right punch, upper-wall exploration (top `jumpSize` rows).

### DFS routine inside strip

`exploreAtGint(a,b,upperWallFlag)`:

- DFS stack seeded with `(a,b)`.
- mark popped node visited in `sieveArray`.
- check neighbors:
  - if exploring upper wall:
    - if neighbor `g.a >= dx`, update `upper_wall_y_punch = min(upper_wall_y_punch, p.b)`.
    - if `g.b < 0`, abort (unexpected lower-wall punch).
  - if exploring left wall:
    - if `g.a >= dx`, immediate return `true` (punched right wall).
  - else if `g` inside block and still prime/unvisited, push.

This is DFS (LIFO stack), not BFS.

### Boundary/frontier representation

- Left frontier: all primes in local columns `a = 0..jumpSize-1`.
- Upper frontier: all primes in local rows `b = dy-jumpSize .. dy-1`.
- Right punch tracking:
  - boolean return of `exploreLeftWall`.
- Upper-wall transfer metric:
  - `upper_wall_y_punch` stores minimum `p.b` among paths that touched/punched right wall while upper-wall search.

### Next-block transition

`getNextBlock()`:

- If left-wall search punches right:
  - `dx *= 2`
  - `dx = min(dx, 1000)`
  - `dy = block_size / dx`
  - return `(x + dx, y)` (note: uses updated `dx`).
- Else:
  - run upper-wall DFS.
  - if `farthest_right < dx/2`, shrink:
    - `dx = 2*farthest_right`
    - `dy = block_size / dx`
  - return `(x, y + upper_wall_y_punch)`.

### Termination of vertical-mode search

`findVerticalMoat()` loop:

- initialize `(x,y) = (real_part, 0)`.
- while `y < x`, process block and move to next.
- if >10 consecutive right shifts, abort and request larger `realPart`.
- success when `y >= x` (path from real axis to line `y=x` blocked => moat certificate for finiteness argument).

Memory:

- per block: full boolean block sieve.
- static prime table + nearest-neighbor list persist.

## 5.4 `SegmentedMoat`

```rust
struct SegmentedMoat /* extends BlockSieve */ {
    // static/shared
    static verbose: bool;
    static jump_size: f64;
    static previous_dy: u32;
    static block_size: u64;
    static sieving_primes_norm_bound: u64;
    static sieving_primes: Vec<Gint>;
    static nearest_neighbors: Vec<Gint>;
    static left_boundary: Vec<Vec<Gint>>; // index == component id
    static component_sizes: Vec<u64>;     // index == component id

    // per segment
    x: u32,  // global strip start real coordinate
    dx: u32, // strip width in local real axis
    dy: u32, // strip height
    right_boundary: Vec<Vec<Gint>>,       // by component id
    has_component_propagated: Vec<bool>,  // by component id
    left_component_lookup: Vec<Vec<u32>>, // local lookup in left boundary strip
}
```

### 5.4.1 Strip geometry (exact)

For each segment at global start `x`:

- `dx = floor(sqrt(blockSize + x^2/4) - x/2)`
- `dy = x + dx`

Real-valued derivation target:

- Solve simultaneously:
  - `dx * dy = blockSize`
  - `dy = x + dx`
- C++ uses `floor` on positive root, so integer product satisfies:
  - `dx*dy <= blockSize` (approximately equal, not exact in integer arithmetic).

Rectangle actually sieved:

- global `A in [x, x+dx)`, `B in [0, dy)`.

Octant region actually explored (trapezoid inside rectangle):

- require `B <= A`.
- local form used in code: `b <= x + a`.

So explored set is:

- `{(A,B): x <= A < x+dx, 0 <= B < dy, B <= A}`.

Because `dy = x+dx`, top boundary grows with `x`; this creates trapezoidal strips that track the line `B=A` farther out.

Strip overlap/advance:

- `shift = floor(dx - jumpSize + 1)`.
- next segment starts at `x_next = x + shift`.
- overlap width is approximately `jumpSize - 1` local columns.

### 5.4.2 Static initialization and origin component identity

`setStatics(js, verbose)`:

1. `jump_size = js + 1e-3`.
2. enforce `3 <= jump_size < 6` (otherwise abort; for smaller jumps caller should use `OctantMoat`).
3. choose `block_size` by jump bucket:
   - `<4`: `1e6`
   - `<4.1`: `1e7`
   - `<4.45`: `5e7`
   - else: `1e9`
4. initialize and precompute `sieving_primes` with `OctantDonutSieve`.
5. build shared nearest-neighbor offsets.
6. `previous_dy = floor(jump_size)`.
7. initialize component id 0 (`main component`) in boundary/state:
   - `left_boundary[0]` starts with `(2,1)`.
   - `component_sizes[0] = 2` (counts both `(1,1)` and `(2,1)`; `(1,1)` is not in boundary due parity traversal rule).
   - add extra seeded points for larger jumps:
     - if `jump_size - 1 > 3`: add `(3,0),(3,2)`, `+2`.
     - if `jump_size - 1 > 4`: add `(4,1)`, `+1`.
     - if `jump_size - 1 > 5`: add `(5,2),(5,4)`, `+2`.

Main/origin component is therefore always component id `0`.

### 5.4.3 Shared prime precomputation

`setSievingPrimes()`:

- runs `OctantDonutSieve(sieving_primes_norm_bound, false)` and copies big primes.

In `callSieve()` per segment:

- while `last_precomputed.norm() < isqrt(max_norm)`: double bound and recompute.
- then choose `smallPrimes` subset with condition `g.norm() <= max_norm` (note: code uses `max_norm`, not `isqrt(max_norm)`).
- call inherited `setSieveArray(); sieve();`.

This static prime list is shared across all segments.

### 5.4.4 Boundary data structures and sizes

Left boundary representation:

- `left_boundary: Vec<Vec<Gint>>`, indexed by component id.
- each `Gint` is local to current strip coordinates.

Right boundary representation:

- `right_boundary: Vec<Vec<Gint>>` per segment instance, same indexing.

Propagation status:

- `has_component_propagated[id]` set true when component reaches right boundary band.

Left boundary lookup:

- `left_component_lookup[a][b] -> component_id`
- allocated as:
  - width: `a = 0 .. < jump_size-1` (integer loop with floating upper bound)
  - height: `previous_dy` rows.
- filled from `left_boundary`.

Boundary bands used in exploration:

- left band test: `p.a < jump_size - 1`.
- right band test: `p.a >= floor(dx - jump_size + 1)`.

### 5.4.5 DFS and component-ID merge algorithm

`exploreComponent(startingIndex, startingFromLeft=true)`:

1. `count = 0` (nodes in left boundary were already counted in previous segment totals).
2. seed DFS stack:
   - from `left_boundary[startingIndex]` if `startingFromLeft`;
   - else from `right_boundary[startingIndex]` and then clear that right-boundary bucket.
3. mark all seeded nodes visited (`sieve=false`).
4. DFS loop:
   - pop `p`.
   - if `p` is in left boundary band (`p.a < jump_size-1`):
     - `index = left_component_lookup[p.a][p.b]`
     - if `index != startingIndex`, merge component `index` into `startingIndex`:
       - `count += component_sizes[index]`
       - `component_sizes[index] = 0` (id recycled later)
       - for every `g` in `left_boundary[index]`:
         - rewrite lookup to `startingIndex`
         - push `g` to DFS stack
         - mark visited in sieve.
   - else (not in left boundary band):
     - `count += 1`
     - if `p.a >= floor(dx - jump_size + 1)`:
       - `has_component_propagated[startingIndex] = true`
       - append `p` to `right_boundary[startingIndex]`.
   - expand neighbors:
     - `h = p + q` for each nearest-neighbor offset.
     - accept iff:
       - `0 <= h.a < dx`
       - `0 <= h.b < dy`
       - `h.b <= x + h.a` (octant constraint in local coords)
       - `sieve[h.a][h.b] == true`
     - then push and mark visited.
5. after DFS, `component_sizes[startingIndex] += count`.

This is strictly DFS (LIFO stack).

### 5.4.6 Segment phases and boundary propagation

`exploreLeftBoundary()`:

1. Iterate component ids in increasing order.
2. For each nonzero `component_sizes[id]`, run `exploreComponent(id, true)`.
3. Cleanup non-main components:
   - for `id >= 1`, if `has_component_propagated[id] == false`, set `component_sizes[id]=0`.
   - this forgets dead-end components.

`exploreRightBoundary()`:

1. Scan right boundary band columns:
   - `a` from `floor(dx - jump_size + 1)` to `dx-1`
   - all `b in 0..dy-1`
2. For each unvisited prime inside octant (`sieve[a][b] && b < a + x`):
   - allocate component id:
     - first reusable id with `component_sizes[id]==0`, searching from `id=1`;
     - if none, append new id (`component_sizes.push(0)`, `has_component_propagated.push(true)`, `right_boundary.push(empty)`).
   - seed that id with `(a,b)` in `right_boundary[id]`.
   - call `exploreComponent(id, false)`.

`runSegment()`:

1. `exploreLeftBoundary()`.
2. If main component propagated (`has_component_propagated[0]`):
   - `exploreRightBoundary()`.
   - transfer boundaries:
     - `left_boundary = right_boundary`.
     - for every `g` in every component:
       - `g.a -= floor(dx - jump_size + 1)` (convert current-local to next-local coordinates).
   - `previous_dy = dy`.
3. Else do nothing further; loop termination handled by caller.

Boundary primes propagate between strips exactly through this `left_boundary = shifted(right_boundary)` handoff.

### 5.4.7 Exact termination condition for `SegmentedMoat`

Global loop (`getCountMainComponent`) is:

```rust
do {
    build segment s at current x;
    s.callSieve();
    s.runSegment();
    propagated = s.hasMainComponentPropagated(); // returns has_component_propagated[0]
    x += floor(dx - jump_size + 1);
} while (propagated);
return component_sizes[0];
```

Therefore termination is exactly:

- stop after first segment where component id 0 fails to touch right boundary band (`p.a >= floor(dx - jump_size + 1)` never happened for id 0 during that segment's DFS).

Interpretation:

- Main component cannot advance into next strip => moat encountered for that jump size within this segmented model.

### 5.4.8 Complexity and memory behavior

- Only boundary and active strip stored, not full disk.
- Storage target is approximately `O(sqrt(X))` boundary state when exploring out to norm scale `X` (as intended by comments/README).
- `component_sizes` vector can grow as new components are discovered near right boundary and shrinks logically via zeroing (ids reused).

## 6. CLI Wiring (`gintmoat.cpp`)

Modes:

- default/origin: `OctantMoat`.
- `--segmented`: `SegmentedMoat`.
- `--vertical`: `VerticalMoat` (requires extra `realPart` argument).

Runtime flow:

- parse `jumpSize`, optional `realPart`, flags.
- segmented mode:
  - `SegmentedMoat::setStatics(jumpSize, verbose)`
  - `SegmentedMoat::getCountMainComponent()`
- vertical mode:
  - `VerticalMoat::setStatics(realPart, jumpSize, verbose)`
  - `VerticalMoat::findVerticalMoat()`
- origin mode:
  - construct `OctantMoat(jumpSize, normBound=0, verbose)`
  - `exploreComponent(0,0)`.

## 7. Rational-Prime Handling and Sharing (Exact behavior)

There is no standalone rational-prime table in the provided code.

What is actually precomputed/shared:

1. Shared Gaussian sieving primes:
   - `VerticalMoat` and `SegmentedMoat` precompute Gaussian primes via `OctantDonutSieve` into static `sieving_primes`.
2. Donut-base primes (above rational 2 and 5) are hardcoded as special cases:
   - `1+i`, `2+i`, `1+2i` are manually added in donut big-prime extraction.
   - cross-off methods in donut classes skip `g.norm() <= 5`.
3. Origin-component seeding in `SegmentedMoat` includes `1+i` count and boundary starts at `2+i`.

For a faithful Rust port, preserve this exact behavior rather than introducing a separate rational-prime subsystem.

## 8. Porting Checklist (Behavior to Preserve)

1. Preserve floating-point tolerance additions (`+1e-3` in moat jump sizes, `1e-10` sector tolerance).
2. Preserve DFS stack order (`Vec::pop`/LIFO), not BFS.
3. Preserve index-based component id semantics and merge direction (merge into currently explored lower index).
4. Preserve boundary band predicates using floating comparisons exactly:
   - `p.a < jump_size - 1`
   - `p.a >= floor(dx - jump_size + 1)`.
5. Preserve coordinate shift on boundary transfer:
   - `g.a -= floor(dx - jump_size + 1)`.
6. Preserve `SegmentedMoat` termination: stop when `has_component_propagated[0] == false`.
7. Preserve precomputed-prime sharing as static/global state in moat modes.
8. Preserve `smallPrimes` filtering condition currently coded in moat classes (`g.norm() <= max_norm`).

## 9. Component/Frontier/Termination by Class

- `SieveBase`, `SieveTemplate<T>`, `OctantSieve`, `BlockSieve`, `SectorSieve`, `OctantDonutSieve`, `BlockDonutSieve`:
  - Component IDs: not used.
  - Origin component: not applicable.
  - Termination: deterministic finite loops over allocated sieve index sets and small-prime lists.
  - Frontier: not a graph traversal class; no DFS/BFS frontier state.

- `OctantMoat`:
  - Component IDs: none; tracks one `currentComponent` at a time.
  - Origin component: explicit call `exploreComponent(0, 0)` with manual seeding.
  - Termination: DFS stack exhaustion; hard abort if origin search exits `normBound`.
  - Frontier: `toExplore` stack (`Vec<Gint>`, LIFO DFS).

- `VerticalMoat`:
  - Component IDs: none.
  - Origin component: not tracked by id; this mode seeks moat in a vertical strip.
  - Termination:
    - success when strip walk reaches `y >= x`,
    - failure/abort on `>10` consecutive right shifts or lower-wall punch in upper-wall DFS.
  - Frontier:
    - DFS stack inside `exploreAtGint`,
    - entry frontiers are left-wall band and upper-wall band.

- `SegmentedMoat`:
  - Component IDs: vector index (`usize`/`u32`) into `component_sizes`, `left_boundary`, `right_boundary`, `has_component_propagated`.
  - Origin component: id `0`, initialized in `setStatics`.
  - Termination: `getCountMainComponent()` stops exactly when `has_component_propagated[0]` is false after a segment.
  - Frontier:
    - DFS stack in `exploreComponent`,
    - persistent boundary frontier transfer via `left_boundary <- shifted(right_boundary)`.
