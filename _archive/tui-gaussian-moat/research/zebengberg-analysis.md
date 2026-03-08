# Analysis: `zebengberg/gaussian-integer-sieve`

## 1. Project structure and file inventory

Cloned to:
- `vendor/gaussian-integer-sieve/` within the original TUI solver workspace

Top-level structure:
- `include/` - C++ headers (`.hpp` only; no `.h` files present)
- `src/` - C++ implementations and CLI entrypoints
- `python/` - Cython wrapper and Python tests
- `setup.py`, `pyproject.toml` - Python build/package config
- `Makefile` - native C++ build/test targets
- `README.md`, `assets/`, etc.

### Exact source inventory read

C++ headers (`include/*.hpp`):
- `BaseSieve.hpp`
- `BlockDonutSieve.hpp`
- `BlockSieve.hpp`
- `cython_bindings.hpp`
- `Moat.hpp`
- `OctantDonutSieve.hpp`
- `OctantSieve.hpp`
- `SectorSieve.hpp`

C++ sources (`src/*.cpp`):
- `BaseSieve.cpp`
- `BlockDonutSieve.cpp`
- `BlockSieve.cpp`
- `cython_bindings.cpp`
- `gintmoat.cpp`
- `gintsieve.cpp`
- `ginttest.cpp`
- `OctantDonutSieve.cpp`
- `OctantMoat.cpp`
- `OctantSieve.cpp`
- `SectorSieve.cpp`
- `SegmentedMoat.cpp`
- `VerticalMoat.cpp`

Python files (`*.py`):
- `setup.py`
- `python/test_gaussianprimes.py`

Also read (important for bindings/build/tests):
- `python/gaussianprimes.pyx`
- `python/gaussianprimes.pxd`
- `Makefile`
- `pyproject.toml`
- `README.md`

## 2. Core architecture

The central abstraction is `SieveBase` (abstract class) + `SieveTemplate<T>` (templated derived helper) in `BaseSieve.hpp`.

### `gint` representation

```cpp
struct gint {
    int32_t a, b;
    uint64_t norm() { return uint64_t(a) * uint64_t(a) + uint64_t(b) * uint64_t(b); }
    double arg() { return atan2(b, a); }
    gint flip() { return gint{b, a}; }
    ...
};
```

Ordering (`operator<`) is by norm, tie-broken by reverse real-part:

```cpp
if (n1 == n2) {
    return g1.a > g2.a;  // larger real part is smaller
} else {
    return n1 < n2;
}
```

### Sieve flow (`SieveBase::run`)

All sieve variants follow:

```cpp
void SieveBase::run()
{
  setSmallPrimes();
  setSieveArray();
  sieve();
}
```

Where `sieve()` iterates all `smallPrimes` and calls virtual `crossOffMultiples(g)`.

## 3. How the sieve generates Gaussian primes (step-by-step)

The reference generation logic is in `OctantSieve` and `OctantDonutSieve`.

### 3.1 Small-prime generation (`OctantSieve::setSmallPrimes`)

This bootstraps Gaussian small primes without precomputed files:

1. Seed `1 + i` manually.
2. Enumerate all first-octant candidates up to norm `<= sqrt(maxNorm)`.
3. Sort by norm.
4. Insert each candidate and its flipped associate (`a+bi` and `b+ai`, excluding axis duplicate when `b=0`).

Code:

```cpp
smallPrimes.emplace_back(gint(1, 1));
...
for (uint32_t a = 2; a <= isqrt(isqrt(maxNorm)); a++) {
  uint32_t bUpper = a <= intersection ? a - 1 : isqrt(isqrt(maxNorm) - a * a);
  for (uint32_t b = 0; b <= bUpper; b++) {
    tempSmallPrimes.push_back(gint(a, b));
  }
}
sort(tempSmallPrimes.begin(), tempSmallPrimes.end());
for (gint g : tempSmallPrimes) {
  smallPrimes.push_back(g);
  if (g.b) { smallPrimes.push_back(g.flip()); }
}
```

### 3.2 Building sieve array

#### Octant boolean sieve (`OctantSieve::setSieveArray`)

Domain: first octant points satisfying `a >= b >= 0`, `a^2+b^2 <= maxNorm`.

```cpp
for (uint32_t a = 0; a <= isqrt(x); a++) {
  uint32_t height = a <= intersection ? a + 1 : isqrt(maxNorm - a * a) + 1;
  vector<bool> column(height, true);
  sieveArray.push_back(column);
}
sieveArray[0][0] = false;
sieveArray[1][0] = false;
```

#### Octant donut sieve (`OctantDonutSieve::setSieveArray`)

Compresses each `10x10` residue block into one `uint32_t` (32 admissible residues modulo `10`):

```cpp
for (uint32_t a = 0; a <= isqrt(x) / 10; a++) {
  uint32_t b = a <= intersection ? a + 1 : isqrt(x / 100 - a * a) + 1;
  uint32_t allOnes = pow(2, 32) - 1;
  vector<uint32_t> column(b, allOnes);
  sieveArray.push_back(column);
}
setFalse(1, 0);
setFalse(0, 1);
```

### 3.3 Crossing off multiples (`crossOffMultiples`)

#### Octant boolean

For each `g = a+bi`, if already crossed off -> return. Otherwise iterate cofactors `c+di` in an octant satisfying norm constraint `N(c+di) <= maxNorm/N(g)`; map product into indexed octant using units/conjugation; mark false.

Core recurrence:

```cpp
int32_t u = c * g.a; // u = ac - bd
int32_t v = c * g.b; // v = bc + ad
...
sieveArray[...] = false;
u -= g.b;
v += g.a;
```

Then un-cross off `g` itself (was crossed at `c=1,d=0`):

```cpp
if (g.a > g.b) sieveArray[g.a][g.b] = true;
else sieveArray[g.b][g.a] = true;
```

#### Octant donut

Same idea, but only for residues coprime to `10` and using hard-coded wheel jumps:

```cpp
if (g.norm() <= 5) { return; }  // skip 1+i, 2+i, 1+2i factors
...
uint32_t d = dStart[c % 10];
...
jump = gapDonut[c % 10][d % 10];
d += jump;
u -= jump * g.b;
v += jump * g.a;
```

Bit-level marking:

```cpp
uint32_t bit = bitDonut[u % 10][v % 10];
sieveArray[u / 10][v / 10] &= ~(1u << bit); // clear bit
```

### 3.4 Collecting resulting primes (`setBigPrimes`)

#### Octant boolean

```cpp
if (maxNorm >= 2) { bigPrimes.emplace_back(1, 1); }
for (uint32_t a = 2; a <= isqrt(maxNorm); a++) {
  uint32_t bUpper = ...; // excludes a=b
  for (uint32_t b = 0; b <= bUpper; b++) {
    if (sieveArray[a][b]) {
      bigPrimes.push_back(gint(a,b));
      if (b) { bigPrimes.push_back(gint(a,b).flip()); }
    }
  }
}
```

#### Octant donut

Manually inserts the primes dividing `10`, then decompresses each set bit in each `uint32_t` block:

```cpp
bigPrimes.emplace_back(1, 1);
bigPrimes.emplace_back(2, 1);
bigPrimes.emplace_back(1, 2);
...
if ((sieveArray[a][b] >> bit) & 1u) {
  gint g(10 * a + realPartDecompress[bit], 10 * b + imagPartDecompress[bit]);
  if ((g.norm() <= x) && (g.a) && (g.a > g.b)) {
    bigPrimes.push_back(g);
    if (g.b) { bigPrimes.push_back(g.flip()); }
  }
}
```

### 3.5 Counting associates

Both octant sieves count first-octant/folded representatives then multiply by 4 quadrants:

```cpp
count *= 4; // four quadrants
```

### 3.6 Block sieve generation (`BlockSieve` / `BlockDonutSieve`)

For rectangular region `[x, x+dx) x [y, y+dy)`:

1. Generate small primes using octant sieve (`OctantSieve` or `OctantDonutSieve` for donut block).
2. Initialize block-local sieve array (`dx x dy` booleans or `(dx/10) x (dy/10)` packed donut words).
3. For each small prime `g=a+bi`, solve integer bounds for cofactor `c+di` so product lands in block:

```cpp
// from BlockSieve/BlockDonutSieve comments
// x <= ac - bd < x + dx
// y <= ad + bc < y + dy
// hence bounds for c and then bounds for d
```

4. Mark each in-block multiple as composite; then restore `g`/`flip(g)` if those coordinates lie in the block.
5. Gather remaining true entries as block primes.

Exact cofactor lower/upper c-bounds (non-axis case) in code:

```cpp
c = (a * x + b * y + N - 1) / N;
cUpper = (a * (x + dx - 1) + b * (y + dy - 1)) / N;
```

And d-bounds use max/min of derived linear constraints:

```cpp
d = int64_t(ceil(max(d1, d2)));
dUpper = int64_t(floor(min(d1, d2)));
```

Donut block variant uses `gapDonut` wheel jumps in the inner loop and skips `g.norm() <= 5`.

### 3.7 Sector sieve generation (`SectorSieve`)

For sector `alpha <= arg(z) < beta` with `norm <= x`:

1. Build shifted columns indexed by real part `a`, where each column starts at
   `heightShifts[a] = ceil(tan(alpha)*a - tolerance)`.
2. Column heights are clipped either by the `beta` ray or by the circle `a^2+b^2=x`.
3. Generate small primes via `OctantSieve(isqrt(x))`.
4. For each small prime `g`, iterate cofactor `(c,d)` in a rotated mini-sector bounded by:
   - angular constraints `alpha-g.arg()` and `beta-g.arg()`
   - radial constraint `c^2+d^2 <= x / N(g)`
5. Mark `sieveArray[u][v - heightShifts[u]] = false`, where `(u,v)=(ac-bd, bc+ad)`.
6. Re-enable `g` if it lies in the target sector and norm bound.
7. Gather all surviving entries and map them back by adding `heightShifts[a]` to imag part.

## 4. Data structures used to store primes and sieve state

### Prime containers
- `vector<gint> smallPrimes`
- `vector<gint> bigPrimes`

### Sieve arrays
- `vector<vector<bool>>` for standard octant/block/sector methods.
- `vector<vector<uint32_t>>` for donut methods, where each `uint32_t` bitset encodes 32 valid residues in a `10x10` tile.

### Donut encoding tables (hard-coded constants)
In donut classes:
- `gapDonut[10][10]` - step size for `d` wheel progression
- `bitDonut[10][10]` - residue -> bit index mapping (`99` marks invalid residue)
- `realPartDecompress[32]`, `imagPartDecompress[32]` - bit index -> residue coordinate
- `dStart[10]` (OctantDonut only) - starting `d` by `c mod 10`

### Moat traversal structures
- Neighbor offsets: `vector<gint> nearestNeighbors`
- DFS stack: `vector<gint> toExplore`
- Connected components: `currentComponent`, `allComponents`
- Segmented mode boundary tracking:
  - `leftBoundary`, `rightBoundary` (`vector<vector<gint>>`)
  - `componentSizes` (`vector<uint64_t>`)
  - `leftComponentLookUp` (`vector<vector<uint32_t>>`)

## 5. Exact Gaussian prime classification rules used in code

This code uses sieve-composite elimination, not a direct closed-form classifier. The effective rules are:

1. Work in first octant/folded representation and reconstruct associates by flips/quadrant symmetry.
2. Explicit special cases:
   - `1 + i` is manually inserted where applicable.
   - Donut variants explicitly add `1+i`, `2+i`, `1+2i` and skip sieving primes with `norm <= 5`:

```cpp
if (g.norm() <= 5) { return; }
```

3. Octant extraction conditions:
   - Candidate coordinates satisfy `a >= 2`, `0 <= b <= bUpper`, with `bUpper` chosen so `a^2+b^2 <= x` and `a=b` excluded.
   - Surviving `true` entries are prime.
   - If `b>0`, include flipped prime `(b,a)`.

4. Donut extraction conditions (after bit decompression):

```cpp
if ((g.norm() <= x) && (g.a) && (g.a > g.b))
```

Then include flip when `g.b != 0`.

5. In `python/test_gaussianprimes.py`, classification is validated as:
   - If imaginary part nonzero, `norm` must be rational prime (`sympy.isprime(n)`).
   - If imaginary part zero, real part must be rational prime (`sympy.isprime(a)`).

```python
if p[1]:
  assert isprime(n)
else:
  assert isprime(p[0])
```

Interpretation: this matches the standard Gaussian-prime characterization, but the C++ code itself computes primality by sieving in `Z[i]` rather than branch-testing congruence classes directly.

## 6. Moat detection (`gintmoat` and moat classes)

`src/gintmoat.cpp` provides three modes:
- default/origin mode: `OctantMoat`
- `--segmented`: `SegmentedMoat`
- `--vertical`: `VerticalMoat`

### 6.1 Neighbor relation
All moat classes build `nearestNeighbors` by Euclidean radius + parity filter:

```cpp
if (u * u + v * v <= jumpSize * jumpSize && (u || v) && abs(u) % 2 == abs(v) % 2)
```

Parity constraint intentionally avoids impossible parity transitions and excludes handling `1+i` in generic traversal; special-cased separately.

### 6.2 `OctantMoat` (origin DFS to a norm bound)

- Builds octant sieve up to `normBound` (auto-selected by jump-size heuristics if not provided).
- DFS from origin or provided starting prime.
- Marks visited primes by setting sieve entries to false.
- If exploration from origin exceeds `normBound`, it aborts with failure to find moat.

Norm bound defaults (when constructor arg `normBound==0`):
- `<2.1 -> 3000`
- `<3 -> 10000`
- `<4 -> 1,100,000`
- `<4.2 -> 20,000,000`
- `<4.4 -> 116,000,000`
- else `17,900,000,000`

### 6.3 `VerticalMoat` (strip-based finite-certificate search)

- Static setup precomputes sieving primes once via `OctantDonutSieve` with bound:

```cpp
sievingPrimesNormBound = uint64_t(1.2 * (sqrt(2) * realPart + dx * dy));
```

- Repeatedly explores blocks `[x,x+dx) x [y,y+dy)` (via inherited `BlockSieve`) from left wall and upper wall.
- If left-wall component punches through right wall, shift right and adapt block shape.
- If upper-wall scan reaches bottom wall, abort/debug.
- Terminates when `y >= x`, declaring moat to octant boundary.

### 6.4 `SegmentedMoat` (main-component size only)

- Uses trapezoidal strips with `dx*dy = blockSize`, `dy = x + dx`.
- Maintains component identities only on boundaries to reduce memory (`O(sqrt(X))` intent).
- Merges components when boundary-frontiers connect; drops non-propagated non-main components.
- Stops once main component no longer propagates to next strip.
- Returns `componentSizes[0]`.

Hard-coded block-size policy by jump size:
- `<4`: `1e6`
- `<4.1`: `1e7`
- `<4.45`: `5e7`
- else: `1e9`

Supported jump-size range in this mode:
- `jumpSize >= 3` and `< 6` (with tiny tolerance added).

## 7. Test cases, known results, benchmark hooks in code

### C++ benchmark/test driver (`src/ginttest.cpp`)

Contains timing loops and assertions:

1. `OctantSieve` vs `OctantDonutSieve` for `2^20..2^30`; asserts identical prime lists after sorting.
2. Random rectangle tests for `BlockSieve` vs `BlockDonutSieve`; asserts equality.
3. Random sector tests for `SectorSieve` vs filtered `OctantDonutSieve`; asserts equality.
4. Thin-sector timings for `2^30..2^40`.

Known moat assertions in this file:
- jump `2`: size `92`, max prime `(42,17)`
- jump `3`: size `380`, max `(84,41)`
- jump `3.5`: size `31221`, max `(976,311)`
- jump `4`: size `347638`, max `(3297,2780)`
- segmented jump `4.3`: size `2386129`

Also includes comment:
- data from 1998 “A stroll through the Gaussian primes”
- note about typo on p.330 vs corrected p.331 for the 3.5 case.

### Python tests (`python/test_gaussianprimes.py`)

Known exact count assertions for `gp.count(10^k)`:
- `10^0: 0`
- `10^1: 16`
- `10^2: 100`
- `10^3: 668`
- `10^4: 4928`
- `10^5: 38404`
- `10^6: 313752`
- `10^7: 2658344`
- `10^8: 23046512`
- `10^9: 203394764`

Also checks small-x exacts (`0..9`), block-specific known examples, explicit expected primes up to norm 10, and moat component sizes:
- `3 -> 380`
- `3.2 -> 31221`
- `4 -> 347638`
- `4.3 -> 2386129`

`test_count_block` references MAA/Gethner example:
- `gp.count_block(20785207 - 10, 0, 20, 10) == 1`

`test_gprimes_block` checks inert rational primes list (OEIS A002496) along line `y=1`.

## 8. Build system and dependencies

## Native C++ build

`Makefile` (clang++, C++11, libc++):

```make
CC = clang++
CFLAGS = -std=c++11 -stdlib=libc++ -I include/
TARGETS = gintsieve ginttest gintmoat
```

Targets:
- `make all` builds object files and executables.
- `make test` runs `./ginttest`.
- `make clean` removes build artifacts.

No CMake present.

### Python/Cython build

`setup.py` builds extension `gaussianprimes` from:
- `python/gaussianprimes.pyx`
- core C++ sources (`cython_bindings.cpp`, `BaseSieve.cpp`, `OctantSieve.cpp`, `OctantDonutSieve.cpp`, `SectorSieve.cpp`, `BlockSieve.cpp`, `OctantMoat.cpp`)

Compiler forced to clang/clang++ via env vars:

```python
os.environ['CC'] = 'clang'
os.environ['CXX'] = 'clang++'
```

Extension flags:
- `-std=c++11 -stdlib=libc++`

Package dependencies (`setup.py`):
- runtime/install: `numpy`, `matplotlib`, `setuptools`, `Cython`, `sympy`

Build-system deps (`pyproject.toml`):
- `setuptools`, `wheel`, `Cython`, `numpy`

## 9. Hardcoded constants and reference values

Major hardcoded constants include:
- Donut wheel tables: `gapDonut`, `bitDonut`, `dStart`, `realPartDecompress`, `imagPartDecompress` (in both donut sieve classes).
- Progress bar width `80.0` (`BaseSieve::printProgress`).
- Verbosity trigger thresholds in bindings:
  - `x >= 1e9` for norm/sector operations
  - `dx*dy >= 1e9` for block operations
- Moat tolerance additions: `1e-3` for jump sizes, sector tolerance `1e-10`.
- Default `OctantMoat` norm bounds keyed by jump-size bins.
- `VerticalMoat` block defaults: `blockSize=1e7`, `dx=1000`, `dy=blockSize/dx`.
- `SegmentedMoat` block-size policy by jump-size bands and initial sieving prime norm bound `1e4`.
- `SegmentedMoat` initialization of main component with `2+i`, plus counting `1+i` implicitly in `componentSizes[0]=2`.

## 10. Notes on fidelity / ground-truth interpretation

- Prime generation is algorithmically sieve-based in `Z[i]`; code does not primarily classify with explicit `(p mod 4)` branches.
- In tests, expected arithmetic properties are checked with `sympy.isprime` on either norm (non-axis) or coordinate (axis).
- Donut methods are mathematically equivalent accelerated sieves that exclude residues divisible by `2` or `5`, then manually include the three Gaussian primes dividing `10`.
- `gintsieve` default mode is `octantDonut` unless flags select other sieve types.
