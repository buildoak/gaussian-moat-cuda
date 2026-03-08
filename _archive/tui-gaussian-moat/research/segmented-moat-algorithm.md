# Segmented Moat Algorithm Specification (zebengberg `gaussian-integer-sieve`)

## 0. Scope

This specification is derived directly from these files:

- `vendor/gaussian-integer-sieve/src/SegmentedMoat.cpp`
- `vendor/gaussian-integer-sieve/src/VerticalMoat.cpp`
- `vendor/gaussian-integer-sieve/src/OctantMoat.cpp`
- `vendor/gaussian-integer-sieve/src/BaseSieve.cpp`
- `vendor/gaussian-integer-sieve/src/OctantSieve.cpp`
- `vendor/gaussian-integer-sieve/src/OctantDonutSieve.cpp`
- `vendor/gaussian-integer-sieve/src/BlockSieve.cpp`
- `vendor/gaussian-integer-sieve/src/BlockDonutSieve.cpp`
- `vendor/gaussian-integer-sieve/include/Moat.hpp`
- `vendor/gaussian-integer-sieve/include/BaseSieve.hpp`
- `vendor/gaussian-integer-sieve/include/OctantSieve.hpp`
- `vendor/gaussian-integer-sieve/include/OctantDonutSieve.hpp`
- `vendor/gaussian-integer-sieve/include/BlockSieve.hpp`
- `vendor/gaussian-integer-sieve/include/BlockDonutSieve.hpp`
- `vendor/gaussian-integer-sieve/src/gintmoat.cpp`
- `research/zebengberg-analysis.md`

The target here is the **segmented/streaming moat detection path** (`SegmentedMoat`) and its comparison with `VerticalMoat`.

## 1. Direct Answers to the Requested Questions

### 1.1 How do they segment the complex plane?

They process the first octant with **overlapping vertical strips** (implemented as rectangles in local coordinates, with a first-octant mask).

For strip start real part `x`:

- local block domain: `a in [0, dx)`, `b in [0, dy)`
- global point represented by local `(a,b)` is `(x+a, b)`
- first-octant constraint enforced during DFS: `b <= x + a`
- geometry constraint for strip shape: `dx * dy = blockSize` and `dy = x + dx`

So each strip is a rectangular sieve region whose valid search subregion is trapezoidal under `b <= x+a`.

### 1.2 How do they track connected components across segments?

They only persist component state on strip boundaries:

- left overlap boundary of current strip (`leftBoundary`)
- right overlap boundary of current strip (`rightBoundary`)
- component sizes by component ID (`componentSizes`)

After finishing a strip, `rightBoundary` is shifted and becomes next strip's `leftBoundary`.

### 1.3 What data structure is used for component tracking?

No union-find is used.

They use:

- `vector<uint64_t> componentSizes` as component-ID -> accumulated size map
- `vector<vector<gint>> leftBoundary/rightBoundary` as frontier lists per component ID
- `vector<vector<uint32_t>> leftComponentLookUp` as local boundary point -> component ID map
- manual merge by rewriting IDs and zeroing merged component sizes

### 1.4 How do they detect moats (trapped condition)?

The main component (ID `0`) is trapped when it does **not** hit the right boundary overlap zone of the current strip.

Implementation condition:

- each component has `hasComponentPropagated[id]`
- if `hasComponentPropagated[0] == false` after exploring left boundary components, algorithm terminates
- returned value is `componentSizes[0]` (size of origin component)

Interpretation: if component cannot reach the overlap zone of width `w = floor(k)`, it cannot jump into the next strip.

### 1.5 How does the sieve work in segments (re-sieve or cache)?

Per strip:

- the strip is fully re-sieved from scratch (`setSieveArray()` + `sieve()` on `BlockSieve`)
- cached global data: precomputed `sievingPrimes` (static) reused across strips
- if insufficient for current `maxNorm`, precomputed bound doubles and primes are regenerated

So: **re-sieve each strip, cache only small-prime pool**.

### 1.6 What strip width/height do they use?

Given `blockSize = B` and strip start `x`:

- `dx = floor( sqrt(B + x^2/4) - x/2 )`
- `dy = x + dx`

Shift between consecutive strips:

- `shift = floor(dx - jumpSize + 1)`

Boundary overlap width effectively:

- `w = floor(jumpSize)` (after internal `+1e-3` tolerance)

Hardcoded `B` policy by jump size `k` (`SegmentedMoat::setStatics`):

- `3 <= k < 4`: `B = 1e6`
- `4 <= k < 4.1`: `B = 1e7`
- `4.1 <= k < 4.45`: `B = 5e7`
- `4.45 <= k < 6`: `B = 1e9`

### 1.7 Memory usage patterns at different scales?

- sieve payload (`vector<vector<bool>>`) is approximately `B/8` bytes plus vector overhead
- boundary lookup grows as `O(w * dy) = O(w * sqrt(X))`
- boundary frontier vectors also grow with `dy`

At large norms, boundary structures dominate unless `B` is very large.

Detailed tables are in Section 6.

### 1.8 How do they handle primes near strip boundaries?

- strips overlap by width `w = floor(k)`
- right-boundary primes of strip `i` are carried to strip `i+1` left boundary by coordinate shift
- left-boundary primes are marked visited immediately in next strip and are not recounted
- components that do not propagate to right boundary are dropped (except main ID handling)

This captures all cross-strip edges because max integer horizontal jump is `floor(k)`.

### 1.9 `VerticalMoat` vs `SegmentedMoat` distinction

`SegmentedMoat`:

- starts from origin component
- counts component size
- uses persistent per-component boundary state and merging
- termination is "main component no longer propagates"

`VerticalMoat`:

- starts at user-specified real part `x=realPart`
- searches for a moat barrier from real axis to `y=x` in moving vertical blocks
- no persistent multi-component ID system across strips
- control logic is wall punching (left wall and upper wall exploration)

## 2. Data Structures (Exact Fields and Roles)

### 2.1 Shared primitive

```text
gint:
  int32_t a, b
  norm() = a*a + b*b (uint64_t)
```

### 2.2 Static state in `SegmentedMoat`

```text
verbose: bool
  Global print control.

jumpSize: double
  Effective jump bound; input + 1e-3 tolerance.

previousdy: uint32_t
  Height of previous strip (needed for left boundary lookup dimensions).

blockSize: uint64_t
  Target strip area B = dx*dy.

sievingPrimesNormBound: uint64_t
  Max norm used to precompute static sieving primes.

sievingPrimes: vector<gint>
  Cached small-prime reservoir used by every strip sieve.

nearestNeighbors: vector<gint>
  Relative offsets (u,v) allowed by jump and parity constraint.

leftBoundary: vector<vector<gint>>
  Persistent component frontiers entering current strip from previous strip.
  Outer index = component ID.

componentSizes: vector<uint64_t>
  componentSizes[id] = accumulated size so far.
  Zero means inactive/free slot.
```

### 2.3 Per-strip instance state in `SegmentedMoat`

```text
x: uint32_t
  Global real-part start of strip.

dx, dy: uint32_t
  Local strip dimensions.

rightBoundary: vector<vector<gint>>
  Frontier points that reach current strip's right overlap zone.
  Indexed by same component ID space.

hasComponentPropagated: vector<bool>
  Propagation flag per component ID for this strip.

leftComponentLookUp: vector<vector<uint32_t>>
  Dimensions: [w][previousdy], w approx floor(jumpSize).
  Maps local left-boundary coordinate (a,b) -> component ID.
```

### 2.4 Sieve state inherited from `BlockSieve`

```text
sieveArray: vector<vector<bool>>
  Dimensions [dx][dy], initially true except 1 and i cases.
  true = prime candidate, false = composite or visited (during DFS).
```

## 3. Full Algorithm Pseudocode (Code-Equivalent)

### 3.1 Build static state

```pseudo
function SEGMENTED_SET_STATICS(k_input, verbose_flag):
    verbose <- verbose_flag
    jumpSize <- k_input + 1e-3

    if jumpSize < 3: fail("use OctantMoat")
    if jumpSize >= 6: fail("unsupported for this implementation")

    if jumpSize < 4:       blockSize <- 1e6
    else if jumpSize < 4.1:  blockSize <- 1e7
    else if jumpSize < 4.45: blockSize <- 5e7
    else:                    blockSize <- 1e9

    sievingPrimesNormBound <- 1e4
    SET_SIEVING_PRIMES()

    nearestNeighbors <- []
    for u from -int(jumpSize) to int(jumpSize)-1:
        for v from -int(jumpSize) to int(jumpSize)-1:
            if u*u + v*v <= jumpSize*jumpSize
               and (u != 0 or v != 0)
               and abs(u) mod 2 == abs(v) mod 2:
                nearestNeighbors.push((u,v))

    previousdy <- floor(jumpSize)

    leftBoundary <- []
    componentSizes <- []

    main_component <- [(2,1)]
    main_size <- 2    // counts (1,1) and (2,1)

    if jumpSize - 1 > 3:
        main_component += [(3,0), (3,2)]
        main_size += 2
    if jumpSize - 1 > 4:
        main_component += [(4,1)]
        main_size += 1
    if jumpSize - 1 > 5:
        main_component += [(5,2), (5,4)]
        main_size += 2

    leftBoundary.push(main_component)   // component ID 0
    componentSizes.push(main_size)
```

### 3.2 Precompute / grow sieving primes cache

```pseudo
function SET_SIEVING_PRIMES():
    // Uses OctantDonutSieve(sievingPrimesNormBound)
    // and stores all resulting Gaussian primes in sievingPrimes.
    d <- OctantDonutSieve(sievingPrimesNormBound, verbose=false)
    d.run()
    sievingPrimes <- d.getBigPrimes()
```

### 3.3 Main streaming loop

```pseudo
function GET_COUNT_MAIN_COMPONENT() -> uint64:
    x <- 0

    repeat:
        dx <- floor( sqrt(blockSize + x*x/4.0) - x/2.0 )
        dy <- x + dx

        s <- new SegmentedMoat(x, dx, dy)
        s.CALL_SIEVE()
        s.RUN_SEGMENT()

        propagated <- s.HAS_MAIN_COMPONENT_PROPAGATED()

        shift <- floor(dx - jumpSize + 1)
        x <- x + shift
    until propagated == false

    return componentSizes[0]
```

### 3.4 Per-strip construction

```pseudo
constructor SegmentedMoat(x, dx, dy):
    create BlockSieve(x, 0, dx, dy, verbose=false)

    if 2*jumpSize > dx:
        fail("block too narrow to contain both boundaries")

    this.x <- x
    this.dx <- dx
    this.dy <- dy

    hasComponentPropagated <- [false] * componentSizes.size()

    w <- floor(jumpSize)
    // Code expression is (a < jumpSize - 1) with integer a;
    // this yields exactly w = floor(jumpSize) columns.

    leftComponentLookUp <- array of shape [w][previousdy], filled 0
    rightBoundary <- vector size componentSizes.size(), each empty vector<gint>

    for each component id in [0 .. leftBoundary.size()-1]:
        for g in leftBoundary[id]:
            leftComponentLookUp[g.a][g.b] <- id
```

### 3.5 Per-strip sieve call

```pseudo
method CALL_SIEVE():
    while sievingPrimes.back().norm() < isqrt(maxNorm):
        sievingPrimesNormBound <- 2 * sievingPrimesNormBound
        SET_SIEVING_PRIMES()

    small <- []
    for g in sievingPrimes:
        if g.norm() <= maxNorm:    // code uses maxNorm threshold directly
            small.push(g)

    setSmallPrimesFromReference(small)
    setSieveArray()  // BlockSieve bool grid [dx][dy]
    sieve()          // cross off multiples
```

### 3.6 DFS with merge semantics

```pseudo
method EXPLORE_COMPONENT(startingID, startingFromLeft=true):
    count_new <- 0

    if startingFromLeft:
        toExplore <- copy(leftBoundary[startingID])
    else:
        toExplore <- copy(rightBoundary[startingID])
        rightBoundary[startingID].clear()

    for g in toExplore:
        sieveArray[g.a][g.b] <- false   // visited

    rightStart <- floor(dx - jumpSize + 1)
    leftWidthThreshold <- jumpSize - 1   // integer compare via p.a < leftWidthThreshold

    while toExplore not empty:
        p <- pop_back(toExplore)

        if p.a < leftWidthThreshold:
            id2 <- leftComponentLookUp[p.a][p.b]
            if id2 != startingID:
                // Merge component id2 into startingID
                count_new <- count_new + componentSizes[id2]
                componentSizes[id2] <- 0

                for g in leftBoundary[id2]:
                    leftComponentLookUp[g.a][g.b] <- startingID
                    toExplore.push(g)
                    sieveArray[g.a][g.b] <- false
        else:
            count_new <- count_new + 1

            if p.a >= rightStart:
                hasComponentPropagated[startingID] <- true
                rightBoundary[startingID].push(p)

        for q in nearestNeighbors:
            h <- p + q
            if 0 <= h.a < dx
               and 0 <= h.b < dy
               and h.b <= x + h.a   // first-octant mask in global coords
               and sieveArray[h.a][h.b] == true:

                toExplore.push(h)
                sieveArray[h.a][h.b] <- false

    componentSizes[startingID] <- componentSizes[startingID] + count_new
```

### 3.7 Left-boundary exploration and pruning

```pseudo
method EXPLORE_LEFT_BOUNDARY():
    for id in 0 .. leftBoundary.size()-1:
        if componentSizes[id] != 0:
            EXPLORE_COMPONENT(id, startingFromLeft=true)

    // prune non-main components that died in this strip
    for id in 1 .. componentSizes.size()-1:
        if hasComponentPropagated[id] == false:
            componentSizes[id] <- 0
```

### 3.8 Right-boundary discovery of new components

```pseudo
method EXPLORE_RIGHT_BOUNDARY():
    rightStart <- floor(dx - jumpSize + 1)

    for a in rightStart .. dx-1:
        for b in 0 .. dy-1:
            if sieveArray[a][b] == true and b < a + x:
                // allocate/reuse component ID (skip ID 0)
                id <- first index >=1 with componentSizes[id] == 0
                if none exists:
                    id <- componentSizes.size()
                    componentSizes.push(0)
                    hasComponentPropagated.push(true)
                    rightBoundary.push(empty vector)

                rightBoundary[id].push((a,b))
                EXPLORE_COMPONENT(id, startingFromLeft=false)
```

### 3.9 Segment finalization and handoff to next strip

```pseudo
method RUN_SEGMENT():
    EXPLORE_LEFT_BOUNDARY()

    if HAS_MAIN_COMPONENT_PROPAGATED():
        EXPLORE_RIGHT_BOUNDARY()

        leftBoundary <- rightBoundary

        shift <- floor(dx - jumpSize + 1)
        for each component vector C in leftBoundary:
            for each point g in C:
                g.a <- g.a - shift

        previousdy <- dy
```

```pseudo
method HAS_MAIN_COMPONENT_PROPAGATED() -> bool:
    return hasComponentPropagated[0]
```

## 4. Boundary Merge Mechanics (Step-by-Step)

This is the critical part for correctness.

1. Start strip `i` with `leftBoundary[id]` lists from strip `i-1`.
2. Build `leftComponentLookUp[a][b] = id` for all points in overlap width.
3. DFS from each active `id` in increasing order.
4. When DFS touches a left-boundary point `p` with `id2 != startingID`, merge:
   - add `componentSizes[id2]` into current running count
   - set `componentSizes[id2] = 0` (slot freed)
   - relabel all left-boundary points of `id2` to `startingID`
   - push those points onto DFS stack (and mark visited)
5. Any explored non-left-boundary prime increments `count_new` for `startingID`.
6. Any explored prime in right overlap zone is appended to `rightBoundary[startingID]`, and propagation flag is set.
7. After DFS completes, accumulated `count_new` is added to `componentSizes[startingID]`.
8. After all left-boundary DFS runs, non-main IDs that did not propagate are dropped.
9. Unvisited right-boundary primes are explored as new components (with reusable IDs).
10. `rightBoundary` becomes next strip `leftBoundary` after shifting local `a` by `-shift`.

This is a streaming connected-component algorithm with explicit frontier reconciliation, not DSU.

## 5. Edge Cases and Boundary Conditions

### 5.1 Jump size tolerance and integer width

Code sets `jumpSize = input + 1e-3`. For integer-like inputs, this forces safe inclusion of borderline integer offsets.

Effective boundary width:

- `w = floor(jumpSize)`

### 5.2 Why overlap width is `w`

Maximum integer horizontal move in one step is `|u| <= floor(jumpSize) = w`.

Therefore any cross-strip edge must involve a vertex within `w` columns of the seam. This is exactly the stored overlap.

### 5.3 Seam inclusion is inclusive on right boundary

Condition `p.a >= floor(dx - jumpSize + 1)` includes points exactly on seam start.

### 5.4 Double-count prevention

Left-boundary points were already counted in previous strips; they are not counted again because `count_new` increments only when `p.a >= jumpSize - 1`.

### 5.5 Width safety constraint

Constructor aborts if `2 * jumpSize > dx`; left and right overlap zones cannot fit otherwise.

### 5.6 `dx` collapse at large norm with fixed `B`

Because `dx ~ B/x`, fixed block area eventually makes `dx` too small for large `x`. Then constructor guard fails.

Minimum useful condition:

- `dx > 2k` (practically `dx >= 2*floor(k)+1`)

### 5.7 First-octant mask in DFS

Even though sieve builds full rectangle `[0,dx) x [0,dy)`, DFS only traverses points satisfying `b <= x+a`. This is required to keep search in first octant.

## 6. Memory Analysis

## 6.1 Exact-ish memory model from implementation

Let:

- `B = dx*dy = blockSize`
- `w = floor(jumpSize)`
- `sizeof(gint)=8` bytes

Approximate per-strip memory:

- sieve bit payload: `B/8` bytes (`vector<bool>` packed bits)
- sieve column vector overhead: about `24*dx` bytes (platform-dependent)
- left lookup table: `4*w*dy` bytes (`uint32_t`)
- two boundary frontier buffers worst-case dense: `2 * w * dy * 8 = 16*w*dy` bytes

Conservative total (ignoring some vector metadata constants):

```text
M_strip_worst ~= B/8 + 24*dx + 20*w*dy bytes
```

Practical boundary memory is often much lower than `16*w*dy`, because only prime points are stored, roughly scaling like `~(w*dy / ln X)` points per boundary.

## 6.2 Requested scale table (`X = 10^8, 10^10, 10^12, 10^14`)

Assumptions:

- analyze at `x ~= floor(sqrt(X/2))` (near first-octant boundary line)
- use the exact `dx` formula from code
- show hardcoded jump-size bands and associated `B`

| jump band | blockSize B | X | x≈sqrt(X/2) | dx | dy | sieve MB (B/8) | leftLookup MB | boundary MB (worst) | total MB (worst) | dx>2k? |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| 3<=k<4 | 1,000,000 | 1e+08 | 7,071 | 138 | 7,209 | 0.125 | 0.087 | 0.346 | 0.561 | yes |
| 3<=k<4 | 1,000,000 | 1e+10 | 70,710 | 14 | 70,724 | 0.125 | 0.849 | 3.395 | 4.369 | yes |
| 3<=k<4 | 1,000,000 | 1e+12 | 707,106 | 1 | 707,107 | 0.125 | 8.485 | 33.941 | 42.551 | no |
| 3<=k<4 | 1,000,000 | 1e+14 | 7,071,067 | 0 | 7,071,067 | 0.125 | 84.853 | 339.411 | 424.389 | no |
| 4<=k<4.1 | 10,000,000 | 1e+08 | 7,071 | 1,207 | 8,278 | 1.250 | 0.132 | 0.530 | 1.941 | yes |
| 4<=k<4.1 | 10,000,000 | 1e+10 | 70,710 | 141 | 70,851 | 1.250 | 1.134 | 4.534 | 6.921 | yes |
| 4<=k<4.1 | 10,000,000 | 1e+12 | 707,106 | 14 | 707,120 | 1.250 | 11.314 | 45.256 | 57.820 | yes |
| 4<=k<4.1 | 10,000,000 | 1e+14 | 7,071,067 | 1 | 7,071,068 | 1.250 | 113.137 | 452.548 | 566.935 | no |
| 4.1<=k<4.45 | 50,000,000 | 1e+08 | 7,071 | 4,370 | 11,441 | 6.250 | 0.183 | 0.732 | 7.270 | yes |
| 4.1<=k<4.45 | 50,000,000 | 1e+10 | 70,710 | 700 | 71,410 | 6.250 | 1.143 | 4.570 | 11.980 | yes |
| 4.1<=k<4.45 | 50,000,000 | 1e+12 | 707,106 | 70 | 707,176 | 6.250 | 11.315 | 45.259 | 62.826 | yes |
| 4.1<=k<4.45 | 50,000,000 | 1e+14 | 7,071,067 | 7 | 7,071,074 | 6.250 | 113.137 | 452.549 | 571.936 | no |
| 4.45<=k<6 | 1,000,000,000 | 1e+08 | 7,071 | 28,284 | 35,355 | 125.000 | 0.707 | 2.828 | 129.214 | yes |
| 4.45<=k<6 | 1,000,000,000 | 1e+10 | 70,710 | 12,078 | 82,788 | 125.000 | 1.656 | 6.623 | 133.569 | yes |
| 4.45<=k<6 | 1,000,000,000 | 1e+12 | 707,106 | 1,411 | 708,517 | 125.000 | 14.170 | 56.681 | 195.886 | yes |
| 4.45<=k<6 | 1,000,000,000 | 1e+14 | 7,071,067 | 141 | 7,071,208 | 125.000 | 141.424 | 565.697 | 832.124 | yes |

Takeaway:

- with fixed `B`, sieve memory is nearly constant
- boundary memory scales with `sqrt(X)`
- low `B` tiers eventually violate `dx > 2k`

## 7. Recommended Strip Height / Width Formula from RAM and Norm Bound

Goal: choose strip geometry that fits RAM and remains valid up to target norm `Xmax`.

### 7.1 Inputs

- jump bound `k`
- RAM budget for per-strip live data `R` bytes
- target norm bound `Xmax`

Derived:

- `w = floor(k + 1e-3)`
- `xmax = floor(sqrt(Xmax / 2))`

### 7.2 Conservative sizing model

Use

```text
R >= (dx*dy)/8 + 20*w*dy + 24*dx
with dy = x + dx
```

At a given `x` (worst-case use `x=xmax`), solve approximately by ignoring `24*dx` first:

```text
R ~= (dy*(dy - x))/8 + 20*w*dy
=> dy^2 + (160*w - x)dy - 8R ~= 0
=> dy ~= (x - 160*w + sqrt((x - 160*w)^2 + 32R)) / 2
=> dx = dy - x
```

Then enforce safety:

- `dx >= 2*w + 1` (stricter integer form of constructor guard)

If this fails, increase RAM budget or reduce `Xmax` / jump tier assumptions.

### 7.3 Equivalent block-area recommendation

After computing feasible `(dx,dy)` at `x=xmax`, set

- `B_recommended = dx * dy`

Then use the code's strip equations per segment:

```text
dx(x) = floor( sqrt(B_recommended + x^2/4) - x/2 )
dy(x) = x + dx(x)
shift(x) = floor(dx(x) - k - 1e-3 + 1)
```

This preserves zebengberg's streaming logic while making `B` RAM-calibrated.

## 8. Key C++ Patterns to Preserve in Reimplementation

- Static shared state across segments (`SegmentedMoat` statics) is intentional.
- DFS visitation uses in-place `sieveArray[a][b]=false`; there is no separate visited bitmap.
- Component deletion and free-list reuse are encoded via `componentSizes[id]==0`.
- Boundary transfer is done by coordinate shift, not global coordinate storage.
- Right boundary search intentionally scans only overlap zone after left-driven exploration.
- Main termination condition is purely propagation-based (`hasComponentPropagated[0]`).
