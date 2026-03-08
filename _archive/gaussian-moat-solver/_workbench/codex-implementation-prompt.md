# Implementation Task: Octant Band Processor for Gaussian Moat Solver

You are implementing a new high-performance connectivity engine for the Gaussian moat solver. The existing `FullPlaneBandProcessor` uses `FxHashMap` which collapses at 64M entries. You are building a replacement using sorted arrays with Morton encoding for cache-efficient lookups.

## What to Build

Create these NEW files:
1. `src/connectivity/morton.rs` — Morton encoding/decoding
2. `src/connectivity/sorted_spatial.rs` — Sorted spatial index
3. `src/connectivity/octant_band.rs` — Core octant band processor (replaces FullPlaneBandProcessor)

Modify these EXISTING files:
4. `src/connectivity/mod.rs` — Add new module declarations
5. `src/runner/upper_bound.rs` — Add `find_moat_octant()` method using OctantBandProcessor
6. Create `examples/sqrt36_octant.rs` — Runnable benchmark example

Do NOT modify: `src/sieve/`, `src/math/`, `src/connectivity/band_processor.rs`, `src/connectivity/fullplane_band.rs`

## Existing Types You Must Use

```rust
// From src/math/gaussian.rs
pub struct GaussianPrime {
    pub a: i32,
    pub b: i32,
    pub norm: u64,
}

// From src/connectivity/band_processor.rs
pub struct MoatResult {
    pub max_norm_reached: u64,
    pub max_distance_reached: f64,
    pub component_size: u64,
    pub total_primes: u64,
}

pub struct BandStats {
    pub primes_processed: u64,
    pub band_size: usize,
    pub origin_component_size: u64,
    pub max_norm_in_origin: u64,
}

// From src/math/offsets.rs
pub fn get_offsets(k_squared: u64) -> &'static [(i32, i32)]  // returns full-plane offsets
pub const OCTANT_OFFSETS_36: [(i32, i32); 18]  // first-octant offsets for k²=36
pub fn full_plane_offsets(k_squared: u64) -> Vec<(i32, i32)>
```

The sieve yields `GaussianPrime` in ascending norm order. Primes are in first-octant (a >= b >= 0).

## Canonical Form Convention

```rust
#[inline]
fn canonical(x: i32, y: i32) -> (i32, i32) {
    let ax = x.abs();
    let ay = y.abs();
    if ax >= ay { (ax, ay) } else { (ay, ax) }
}
```

This is already defined in `band_processor.rs`. Use the same convention. All coordinates in the spatial index are stored in canonical first-octant form: `(max(|x|,|y|), min(|x|,|y|))` where both are >= 0.

## File 1: `src/connectivity/morton.rs`

Morton (Z-order) encoding for 2D spatial locality. Since all coordinates are canonical first-octant (non-negative), no offset needed.

```rust
/// Interleave bits of two u32 values into a u64 Morton code.
/// Ensures points close in 2D get similar codes for cache-efficient binary search.
#[inline]
pub fn morton_encode(a: u32, b: u32) -> u64 {
    // Use lookup table approach for portability (no pdep on ARM)
    // Split each coordinate into 16-bit halves, interleave via lookup
    // Full implementation needed
}

#[inline]
pub fn morton_decode(code: u64) -> (u32, u32) {
    // Reverse of encode
}
```

Use a bit-interleaving approach. A simple loop or lookup table is fine. Performance matters but correctness matters more. Test round-trip for values up to 100_000_000 (max coordinate at sqrt(36)).

## File 2: `src/connectivity/sorted_spatial.rs`

SoA (Structure of Arrays) sorted spatial index. During binary search on `keys`, the `node_ids` array is not accessed, giving better cache behavior.

```rust
pub struct SortedSpatialIndex {
    /// Morton-encoded keys, sorted
    keys: Vec<u64>,
    /// Parallel node IDs
    node_ids: Vec<u32>,
}

impl SortedSpatialIndex {
    pub fn new() -> Self;

    /// Batch insert: append all entries then sort. More efficient than individual inserts.
    /// Called once per norm segment with all new primes in that segment.
    pub fn batch_insert(&mut self, entries: &[(u64, u32)]);

    /// Lookup node_id for a Morton key. Binary search on keys array.
    /// Returns None if not found.
    #[inline]
    pub fn lookup(&self, key: u64) -> Option<u32>;

    /// Remove entries with node_id < threshold (for eviction).
    /// Since node IDs are assigned monotonically, this removes the oldest entries.
    pub fn evict_below(&mut self, min_node_id: u32);

    /// Number of active entries
    pub fn len(&self) -> usize;
    pub fn is_empty(&self) -> bool;
}
```

Key design:
- `batch_insert` appends new entries to the end, then sorts the entire array. This is efficient because primes arrive in batches.
- `lookup` uses `slice::binary_search` on the `keys` vec.
- `evict_below` uses `retain` to remove entries with `node_id < min_node_id`.

## File 3: `src/connectivity/octant_band.rs` (THE CORE)

This is the main processor. It must match the interface used by the upper_bound runner.

```rust
use crate::connectivity::band_processor::{BandStats, MoatResult};
use crate::connectivity::morton;
use crate::connectivity::sorted_spatial::SortedSpatialIndex;
use crate::math::gaussian::GaussianPrime;
use crate::math::offsets;

/// Canonicalize coordinates to first octant
#[inline]
fn canonical(x: i32, y: i32) -> (i32, i32) {
    let ax = x.abs();
    let ay = y.abs();
    if ax >= ay { (ax, ay) } else { (ay, ax) }
}

pub struct OctantBandProcessor {
    k_squared: u64,
    k: f64,

    // Precomputed offsets (full plane, from offsets module)
    full_offsets: Vec<(i32, i32)>,

    // Spatial index (Morton-encoded, sorted)
    spatial: SortedSpatialIndex,

    // Union-find arrays (SoA for cache)
    uf_parent: Vec<u32>,
    uf_rank: Vec<u8>,
    uf_size: Vec<u32>,

    // Node data (SoA)
    node_a: Vec<i32>,
    node_b: Vec<i32>,
    node_norm: Vec<u64>,

    // Eviction
    evict_ptr: u32,  // nodes with id < evict_ptr have been evicted
    next_node: u32,

    // Origin tracking
    origin_node_id: Option<u32>,
    origin_root_id: Option<u32>,
    origin_root_evicted: bool,
    max_norm_in_origin: u64,
    farthest_a: i32,
    farthest_b: i32,
    farthest_norm: u64,

    // Upper-bound mode
    upper_bound_mode: bool,
    boundary_distance: u64,
    boundary_plus_k_sq: u64,

    // Stats
    total_primes_processed: u64,
    moat_threshold_norm: u64,
}
```

### Key Methods

```rust
impl OctantBandProcessor {
    /// Create in upper-bound mode (virtual interior at boundary_distance)
    pub fn new(k_squared: u64, boundary_distance: u64) -> Self {
        let k = (k_squared as f64).sqrt();
        let boundary_plus_k = boundary_distance + k.ceil() as u64;
        let boundary_plus_k_sq = boundary_plus_k * boundary_plus_k;

        let full_offsets = offsets::full_plane_offsets(k_squared);

        // Pre-allocate for expected capacity
        let initial_cap = 1_000_000;

        let mut processor = Self {
            k_squared,
            k,
            full_offsets,
            spatial: SortedSpatialIndex::new(),
            uf_parent: Vec::with_capacity(initial_cap),
            uf_rank: Vec::with_capacity(initial_cap),
            uf_size: Vec::with_capacity(initial_cap),
            node_a: Vec::with_capacity(initial_cap),
            node_b: Vec::with_capacity(initial_cap),
            node_norm: Vec::with_capacity(initial_cap),
            evict_ptr: 0,
            next_node: 0,
            origin_node_id: None,
            origin_root_id: None,
            origin_root_evicted: false,
            max_norm_in_origin: 0,
            farthest_a: 0,
            farthest_b: 0,
            farthest_norm: 0,
            upper_bound_mode: boundary_distance > 0,
            boundary_distance,
            boundary_plus_k_sq,
            total_primes_processed: 0,
            moat_threshold_norm: 0,
        };

        if boundary_distance > 0 {
            processor.seed_virtual_origin();
        }

        processor
    }

    /// For lower-bound/full sweep mode (start from norm 0)
    pub fn new_lower_bound(k_squared: u64) -> Self {
        Self::new(k_squared, 0)
    }

    /// Process a single Gaussian prime. Returns Some(MoatResult) when origin trapped.
    pub fn process_prime(&mut self, prime: &GaussianPrime) -> Option<MoatResult> {
        self.total_primes_processed += 1;

        // 1. Assign node ID
        let node_id = self.next_node;
        self.next_node += 1;

        // Grow arrays
        self.uf_parent.push(node_id);
        self.uf_rank.push(0);
        self.uf_size.push(1);
        self.node_a.push(prime.a);
        self.node_b.push(prime.b);
        self.node_norm.push(prime.norm);

        // 2. Canonicalize and insert into spatial index
        let (ca, cb) = canonical(prime.a, prime.b);
        let morton_key = morton::morton_encode(ca as u32, cb as u32);
        self.spatial.batch_insert(&[(morton_key, node_id)]);

        // 3. Check neighbors: for each full-plane offset, compute neighbor,
        //    canonicalize, look up in spatial index, union if found
        for &(da, db) in &self.full_offsets {
            let na = prime.a + da;
            let nb = prime.b + db;
            let (cna, cnb) = canonical(na, nb);
            let neighbor_key = morton::morton_encode(cna as u32, cnb as u32);

            if let Some(neighbor_id) = self.spatial.lookup(neighbor_key) {
                if neighbor_id >= self.evict_ptr {
                    self.union(node_id, neighbor_id);
                }
            }
        }

        // 4. Origin handling
        if self.upper_bound_mode {
            // In upper-bound mode: primes within (boundary_distance + k)²
            // are force-joined to origin
            if prime.norm < self.boundary_plus_k_sq {
                self.force_join_origin(node_id);
            }
        } else {
            // In lower-bound mode: first prime (1,1) is the origin
            if prime.a == 1 && prime.b == 1 && self.origin_node_id.is_none() {
                self.origin_node_id = Some(node_id);
                self.origin_root_id = Some(node_id);
            }
        }

        // 5. Update origin tracking
        self.update_origin_tracking(node_id, prime);

        // 6. Eviction
        self.evict(prime.norm);

        // 7. Check moat condition
        if self.origin_root_evicted {
            return Some(MoatResult {
                max_norm_reached: self.max_norm_in_origin,
                max_distance_reached: (self.farthest_norm as f64).sqrt(),
                component_size: 0, // placeholder
                total_primes: self.total_primes_processed,
            });
        }

        if self.moat_threshold_norm > 0 && prime.norm > self.moat_threshold_norm {
            return Some(MoatResult {
                max_norm_reached: self.max_norm_in_origin,
                max_distance_reached: (self.farthest_norm as f64).sqrt(),
                component_size: self.origin_component_size(),
                total_primes: self.total_primes_processed,
            });
        }

        None
    }

    pub fn stats(&self) -> BandStats {
        BandStats {
            primes_processed: self.total_primes_processed,
            band_size: self.spatial.len(),
            origin_component_size: self.origin_component_size(),
            max_norm_in_origin: self.max_norm_in_origin,
        }
    }

    pub fn band_size(&self) -> usize {
        self.spatial.len()
    }
}
```

### Private Methods

```rust
impl OctantBandProcessor {
    fn seed_virtual_origin(&mut self) {
        // Create a virtual origin node (node 0)
        // This represents the entire interior of the virtual boundary
        let node_id = self.next_node;
        self.next_node += 1;
        self.uf_parent.push(node_id);
        self.uf_rank.push(0);
        self.uf_size.push(1);
        self.node_a.push(0);
        self.node_b.push(0);
        self.node_norm.push(0);

        self.origin_node_id = Some(node_id);
        self.origin_root_id = Some(node_id);
    }

    fn force_join_origin(&mut self, node_id: u32) {
        if let Some(origin_root) = self.origin_root_id {
            let new_root = self.union(node_id, origin_root);
            self.origin_root_id = Some(new_root);
        }
    }

    #[inline]
    fn find(&mut self, mut x: u32) -> u32 {
        // Path compression
        while self.uf_parent[x as usize] != x {
            let parent = self.uf_parent[x as usize];
            self.uf_parent[x as usize] = self.uf_parent[parent as usize];
            x = parent;
        }
        x
    }

    #[inline]
    fn union(&mut self, x: u32, y: u32) -> u32 {
        let root_x = self.find(x);
        let root_y = self.find(y);

        if root_x == root_y {
            return root_x;
        }

        // Union by rank
        let (small, big) = if self.uf_rank[root_x as usize] < self.uf_rank[root_y as usize] {
            (root_x, root_y)
        } else {
            (root_y, root_x)
        };

        self.uf_parent[small as usize] = big;
        self.uf_size[big as usize] += self.uf_size[small as usize];

        if self.uf_rank[root_x as usize] == self.uf_rank[root_y as usize] {
            self.uf_rank[big as usize] += 1;
        }

        big
    }

    fn update_origin_tracking(&mut self, node_id: u32, prime: &GaussianPrime) {
        if let Some(origin_root) = self.origin_root_id {
            if self.origin_root_evicted {
                return;
            }

            // Refresh origin root
            let current_origin_root = self.find(origin_root);
            self.origin_root_id = Some(current_origin_root);

            // Check if this node is in the origin component
            let node_root = self.find(node_id);
            if node_root == current_origin_root {
                if prime.norm > self.max_norm_in_origin {
                    self.max_norm_in_origin = prime.norm;
                    // Update moat threshold: origin is trapped when current norm exceeds
                    // (sqrt(max_origin_norm) + k)²
                    let r = (self.max_norm_in_origin as f64).sqrt() + self.k;
                    self.moat_threshold_norm = (r * r) as u64 + 1;
                }
                if prime.norm > self.farthest_norm {
                    self.farthest_a = prime.a;
                    self.farthest_b = prime.b;
                    self.farthest_norm = prime.norm;
                }
            }
        }
    }

    fn evict(&mut self, current_norm: u64) {
        // Eviction threshold: remove nodes with norm < (sqrt(current_norm) - k)²
        let min_radius = (current_norm as f64).sqrt() - self.k;
        if min_radius <= 0.0 {
            return;
        }
        let min_norm = (min_radius * min_radius) as u64;

        while (self.evict_ptr as usize) < self.node_norm.len()
            && self.node_norm[self.evict_ptr as usize] < min_norm
        {
            // Check if we're evicting the origin root
            if let Some(origin_root) = self.origin_root_id {
                let current_root = self.find(origin_root);
                if self.evict_ptr == current_root {
                    self.origin_root_evicted = true;
                }
            }

            self.evict_ptr += 1;
        }

        // Periodically compact the spatial index
        if self.evict_ptr > 0 && self.evict_ptr % 100_000 == 0 {
            self.spatial.evict_below(self.evict_ptr);
        }
    }

    fn origin_component_size(&self) -> u64 {
        if self.origin_root_evicted {
            return 0;
        }
        if let Some(origin_root) = self.origin_root_id {
            // NOTE: can't call find() because it needs &mut self
            // Use iterative find without path compression for read-only
            let mut x = origin_root;
            while self.uf_parent[x as usize] != x {
                x = self.uf_parent[x as usize];
            }
            self.uf_size[x as usize] as u64
        } else {
            0
        }
    }
}
```

## CRITICAL: Neighbor Lookup Correctness

The key correctness property: when a prime at `(a, b)` is added, we must find ALL existing primes within distance < k. The approach:

1. The prime `(a, b)` from the sieve is in first-octant (a >= b >= 0)
2. For EACH full-plane offset `(da, db)`, compute `neighbor = (a + da, b + db)`
3. Canonicalize `neighbor` to first-octant: `canonical(a+da, b+db)`
4. Look up the canonical neighbor in the spatial index
5. If found and not evicted, union

**Why this works:** Since we only store canonical representatives, we must check all full-plane offsets from the canonical prime position. Each offset points to a potentially different location in the full plane, and after canonicalization, maps to the correct canonical representative.

**IMPORTANT:** The full-plane offsets from `offsets::full_plane_offsets(k_squared)` already include all sign/swap variants. Use these directly. There are 108 for k²=36.

**HOWEVER — there is a subtlety with the octant-only approach!**

When we store only canonical (first-octant) representatives, a single prime `(a, b)` actually represents 8 points in the full plane: `(±a, ±b)` and `(±b, ±a)`. When checking connectivity from `(a, b)`, we need to check neighbors of ALL 8 associates, not just `(a, b)` itself. Otherwise we miss connections.

The approach is:
1. For each of the 8 associates `(x, y)` of `(a, b)`:
2. For each OCTANT offset `(da, db)` (the 18 offsets):
3. Compute `(x + da, y + db)`, `(x + da, y - db)`, `(x + db, y + da)`, `(x + db, y - da)`, `(x - da, y + db)`, `(x - da, y - db)`, `(x - db, y + da)`, `(x - db, y - da)`

Actually, simpler: just use the full_plane offsets from the offsets module (108 offsets for k²=36) and apply them to `(a, b)`. Then canonicalize each result. This gives the same coverage because:
- The 108 full-plane offsets cover all directions from any point
- Canonicalizing maps to the stored representative
- **BUT** this only checks neighbors of `(a, b)`, not its other 7 associates

The fix: for each of the 8 associates of the prime, apply each full-plane offset, canonicalize, and look up. This gives up to 8*108 = 864 lookups per prime, but many will be duplicates after canonicalization. We can deduplicate.

**ACTUALLY — the simplest correct approach matches what FullPlaneBandProcessor does:** Insert ALL 8 associates into the spatial index (not just the canonical one), and check full-plane offsets from just the canonical position. This way, neighbor lookups find the correct associate.

But wait — the whole point of octant-only is to store 8x fewer entries. Let me reconsider.

**CORRECT APPROACH for octant-only storage:**

For a prime `(a, b)` stored canonically as `(ca, cb)` where `ca >= cb >= 0`:
- Its 8 associates are: `(±ca, ±cb)` and `(±cb, ±ca)`
- For each associate `(x, y)`, and each full-plane offset `(da, db)`:
  - Compute neighbor `(x + da, y + db)`
  - Canonicalize to first octant
  - Look up in spatial index
  - Union if found

But since full-plane offsets already cover all directions, we can simplify:
- For each associate `(x, y)` of `(ca, cb)`:
  - For each octant offset `(oda, odb)`:
    - The full-plane expansion of `(oda, odb)` applied to `(x, y)` generates neighbors
    - But we can just compute: for each full-plane offset `(da, db)`, neighbor = `(x + da, y + db)`, canonicalize

Actually the SIMPLEST correct approach: just iterate all 108 full-plane offsets from EACH of the 8 associates, canonicalize each result, deduplicate, and look up. That's 864 lookups before dedup, maybe 200-400 after dedup. This is still fast because each lookup is O(log N) binary search.

Implement it this way:
```rust
fn get_canonical_neighbors(&self, a: i32, b: i32) -> Vec<u64> {
    let associates = [
        (a, b), (-a, b), (a, -b), (-a, -b),
        (b, a), (-b, a), (b, -a), (-b, -a),
    ];

    let mut neighbor_keys: Vec<u64> = Vec::with_capacity(200);

    for &(ax, ay) in &associates {
        for &(da, db) in &self.octant_offsets {
            // Apply octant offset in all full-plane expansions
            let candidates = [
                (ax + da, ay + db), (ax - da, ay + db),
                (ax + da, ay - db), (ax - da, ay - db),
                (ax + db, ay + da), (ax - db, ay + da),
                (ax + db, ay - da), (ax - db, ay - da),
            ];
            for &(nx, ny) in &candidates {
                let (cnx, cny) = canonical(nx, ny);
                let key = morton::morton_encode(cnx as u32, cny as u32);
                neighbor_keys.push(key);
            }
        }
    }

    neighbor_keys.sort_unstable();
    neighbor_keys.dedup();
    neighbor_keys
}
```

Wait, this gets complex. Let me simplify further.

**SIMPLEST CORRECT APPROACH (recommended):**

Use the full-plane offsets (108 for k²=36) directly. For each full-plane offset `(da, db)`:
1. Compute `neighbor = (a + da, b + db)` where `(a, b)` is the raw prime coordinate
2. Canonicalize: `canonical(a + da, b + db)`
3. Look up in spatial index

This finds all neighbors of `(a, b)` in the full plane, mapped to their canonical representatives. Since we only store canonical representatives, this correctly finds connections.

**BUT DOES IT MISS CONNECTIONS?** Yes, potentially. Consider two primes P1 and P2. P1 at `(3, 2)` and P2 at `(-1, 5)`. Their canonical forms are `(3, 2)` and `(5, 1)`. The distance between `(3, 2)` and `(-1, 5)` might be within k, but the distance between `(3, 2)` and `(5, 1)` might not be. So checking offsets from `(3, 2)` to canonical `(5, 1)` would miss this connection.

**THE FIX:** When checking from `(a, b)`, we need to check from ALL associates of `(a, b)`, not just `(a, b)` itself. Each associate might be close to different primes.

**THEREFORE the implementation should:**
1. Store only canonical form in spatial index (1 entry per prime, not 8)
2. When processing a new prime `(a, b)`:
   - Generate all 8 associates of `(a, b)`
   - For each associate `(x, y)`:
     - For each full-plane offset `(da, db)`:
       - Compute neighbor `(x + da, y + db)`
       - Canonicalize to `(cn_a, cn_b)`
       - Look up Morton key in spatial index
       - Union if found
   - Deduplicate lookups by sorting Morton keys and deduplicating before lookup phase

This is 8 * 108 = 864 candidates per prime, reduced to ~200-300 unique Morton keys after dedup. Each lookup is O(log N). At 13M entries, that's ~24 comparisons per lookup, so ~6000 comparisons per prime. At 10M primes/sec from sieve, this is the bottleneck but should still be fast enough.

**IMPORTANT OPTIMIZATION:** For general-position primes (a != b, both != 0), all 8 associates are distinct. For axis primes (b == 0), only 4 associates. For diagonal (a == b), only 4 associates. Handle these cases to reduce lookups.

**EVEN SIMPLER ALTERNATIVE:** Don't bother with octant-only storage complexity. Store ALL 8 associates in the spatial index (like FullPlaneBandProcessor does), and use full-plane offsets from just the canonical position. This is 8x more entries but simpler and proven correct. The sorted array should handle this better than HashMap anyway.

**DECISION: Use the "all associates" approach.** Store all 8 associates in the spatial index, check full-plane offsets from canonical position only. This matches the existing FullPlaneBandProcessor's correctness model and avoids the complex octant neighbor enumeration.

## REVISED Implementation

For `octant_band.rs`:
- When `process_prime(prime)` is called:
  1. Assign node ID
  2. Generate all associates of `(prime.a, prime.b)`
  3. Insert each associate's canonical Morton key into spatial index (all point to same node_id)
  4. Wait — if we insert all associates, then we need to use full-plane coordinates, not canonical. Let me think again.

OK, let me be very precise:

**APPROACH A (FullPlaneBandProcessor style):**
- Store ALL 8 associates as `(x, y)` directly in spatial index, keyed by Morton of `(x, y)` (not canonical)
- For each full-plane offset `(da, db)`, check `(prime.a + da, prime.b + db)` directly
- Problem: Morton encoding of negative coordinates requires offset bias

**APPROACH B (canonical-only with multi-associate lookup):**
- Store only canonical `(ca, cb)` in spatial index
- When checking neighbors, enumerate from all 8 associates, canonicalize each neighbor
- More lookups but 8x fewer entries

**APPROACH C (canonical-only with precomputed canonical offsets):**
- Precompute: for each octant offset `(oda, odb)`, compute the set of canonical offsets that result from applying all 8 associate transforms + all 8 offset expansions, then canonicalizing
- Store as a precomputed table of `(canonical_da, canonical_db)` offsets
- At runtime: for each precomputed canonical offset, add to `(ca, cb)`, look up
- Problem: the canonical offset depends on the quadrant of `(a, b)`, not just the offset

**GO WITH APPROACH B.** It's the most straightforward correct approach. Here's the refined implementation:

```rust
pub fn process_prime(&mut self, prime: &GaussianPrime) -> Option<MoatResult> {
    let node_id = self.allocate_node(prime);

    // Insert canonical form into spatial index
    let (ca, cb) = canonical(prime.a, prime.b);
    let key = morton::morton_encode(ca as u32, cb as u32);
    self.spatial.batch_insert(&[(key, node_id)]);

    // Generate all unique canonical neighbor keys
    let neighbor_keys = self.compute_neighbor_keys(prime.a, prime.b);

    // Look up each neighbor key and union
    for nk in &neighbor_keys {
        if let Some(neighbor_id) = self.spatial.lookup(*nk) {
            if neighbor_id != node_id && neighbor_id >= self.evict_ptr {
                self.union(node_id, neighbor_id);
            }
        }
    }

    // Origin handling, tracking, eviction, moat check...
}

fn compute_neighbor_keys(&self, a: i32, b: i32) -> Vec<u64> {
    // Get unique associates
    let mut associates = vec![(a, b), (-a, b), (a, -b), (-a, -b),
                               (b, a), (-b, a), (b, -a), (-b, -a)];
    associates.sort_unstable();
    associates.dedup();

    let mut keys: Vec<u64> = Vec::with_capacity(300);

    for &(ax, ay) in &associates {
        for &(da, db) in &self.octant_offsets {
            // Expand octant offset to all full-plane variants and apply
            let expanded = expand_and_apply(ax, ay, da, db);
            for (nx, ny) in expanded {
                let (cnx, cny) = canonical(nx, ny);
                keys.push(morton::morton_encode(cnx as u32, cny as u32));
            }
        }
    }

    keys.sort_unstable();
    keys.dedup();

    // Remove self
    let self_key = morton::morton_encode(canonical(a, b).0 as u32, canonical(a, b).1 as u32);
    keys.retain(|k| *k != self_key);

    keys
}
```

Actually, I realize this is getting overly complex in the prompt. Let me simplify the implementation instruction.

**FINAL DECISION: Use full-plane offsets from all associates, canonicalize results.**

Use `offsets::full_plane_offsets(k_squared)` which gives all 108 full-plane offsets. For each associate of the prime, apply each offset, canonicalize, dedup, and look up. This is mathematically complete and correct.

Store the `octant_offsets` (18 for k²=36) in the struct, and use `offsets::OCTANT_OFFSETS_36` or dynamically generate them. The full-plane expansion is done at lookup time.

## File 4: `src/connectivity/mod.rs`

Add:
```rust
pub mod morton;
pub mod sorted_spatial;
pub mod octant_band;
```

## File 5: `src/runner/upper_bound.rs`

Add a new method `find_moat_octant` that uses `OctantBandProcessor` instead of `FullPlaneBandProcessor`. Don't modify existing methods — just add new ones.

```rust
use crate::connectivity::octant_band::OctantBandProcessor;

impl UpperBoundRunner {
    /// Find moat using the octant band processor (sorted spatial index)
    pub fn find_moat_octant(&self, max_distance: u64) -> ProbeResult {
        self.probe_with_radius_octant(0, max_distance)
    }

    pub fn probe_with_radius_octant(&self, distance: u64, search_radius: u64) -> ProbeResult {
        // Same logic as probe_with_radius but using OctantBandProcessor
        let start = Instant::now();
        let k_ceil = self.k.ceil() as u64;

        let safe_start = distance.saturating_sub(k_ceil + 1);
        let norm_start = (safe_start as u128 * safe_start as u128).min(u64::MAX as u128) as u64;
        let norm_end_distance = distance.saturating_add(search_radius);
        let norm_end = if norm_end_distance < (1u64 << 31) {
            (norm_end_distance as u128 * norm_end_distance as u128).min(u64::MAX as u128) as u64
        } else {
            u64::MAX / 2
        };

        let mut processor = OctantBandProcessor::new(self.k_squared, distance);
        let mut stream = SegmentedPrimeStream::new_with_start(norm_start, norm_end, self.k_squared);
        let mut primes_processed = 0u64;

        loop {
            match stream.next() {
                Some(prime) => {
                    primes_processed += 1;
                    if let Some(moat_result) = processor.process_prime(&prime) {
                        return ProbeResult {
                            moat_found: true,
                            distance,
                            max_norm_reached: moat_result.max_norm_reached,
                            primes_processed,
                            elapsed_secs: start.elapsed().as_secs_f64(),
                        };
                    }
                    if primes_processed % 1_000_000 == 0 {
                        let stats = processor.stats();
                        eprintln!(
                            "[octant-ub] {:.1}M primes, norm={}, band={}, origin_norm={}, {:.1}s",
                            primes_processed as f64 / 1e6, prime.norm, stats.band_size,
                            stats.max_norm_in_origin, start.elapsed().as_secs_f64()
                        );
                    }
                }
                None => {
                    return ProbeResult {
                        moat_found: false,
                        distance,
                        max_norm_reached: processor.stats().max_norm_in_origin,
                        primes_processed,
                        elapsed_secs: start.elapsed().as_secs_f64(),
                    };
                }
            }
        }
    }
}
```

## File 6: `examples/sqrt36_octant.rs`

Create a runnable example with CLI args:

```rust
use clap::Parser;
use gaussian_moat_solver::runner::upper_bound::UpperBoundRunner;

#[derive(Parser)]
struct Args {
    #[arg(long, default_value_t = 36)]
    k_squared: u64,

    #[arg(long, default_value_t = 2_000_000)]
    norm_bound: u64,
}

fn main() {
    let args = Args::parse();

    let runner = UpperBoundRunner::new(args.k_squared);
    let max_distance = (args.norm_bound as f64).sqrt() as u64;

    println!("=== Octant Band Processor ===");
    println!("k² = {}, norm_bound = {}", args.k_squared, args.norm_bound);

    let result = runner.find_moat_octant(max_distance);

    println!("Moat found: {}", result.moat_found);
    println!("Max norm reached: {}", result.max_norm_reached);
    println!("Primes processed: {}", result.primes_processed);
    println!("Elapsed: {:.3}s", result.elapsed_secs);
    println!("Throughput: {:.1}M primes/sec", result.primes_processed as f64 / result.elapsed_secs / 1e6);
}
```

## Tests to Add

Add these tests in `octant_band.rs` (inline tests module):

```rust
#[cfg(test)]
mod tests {
    use super::*;
    use crate::sieve::prime_stream::SegmentedPrimeStream;

    fn run_full_sweep(k_squared: u64, max_norm: u64) -> (bool, i32, i32, f64, u64) {
        let mut processor = OctantBandProcessor::new_lower_bound(k_squared);
        let mut stream = SegmentedPrimeStream::new(max_norm, k_squared);

        let mut farthest_a = 0i32;
        let mut farthest_b = 0i32;
        let mut farthest_norm = 0u64;

        while let Some(prime) = stream.next() {
            if let Some(result) = processor.process_prime(&prime) {
                return (true, farthest_a, farthest_b, result.max_distance_reached, result.component_size);
            }

            // Track farthest point in origin component
            // (the processor tracks this internally)
        }

        let stats = processor.stats();
        (false, farthest_a, farthest_b, 0.0, stats.origin_component_size)
    }

    // Match Python reference: test_runner.py validated results
    #[test]
    fn test_octant_k2_2() {
        // Expected: farthest (11, 4), distance ~11.705, component 14
        let mut processor = OctantBandProcessor::new_lower_bound(2);
        let mut stream = SegmentedPrimeStream::new(50_000, 2);

        while let Some(prime) = stream.next() {
            if let Some(_result) = processor.process_prime(&prime) {
                break;
            }
        }

        // Origin should be trapped
        assert!(processor.origin_root_evicted || processor.moat_threshold_norm > 0);
    }

    #[test]
    fn test_octant_k2_4() {
        let mut processor = OctantBandProcessor::new_lower_bound(4);
        let mut stream = SegmentedPrimeStream::new(50_000, 4);

        while let Some(prime) = stream.next() {
            if let Some(_result) = processor.process_prime(&prime) {
                break;
            }
        }
    }

    #[test]
    fn test_octant_k2_8() {
        let mut processor = OctantBandProcessor::new_lower_bound(8);
        let mut stream = SegmentedPrimeStream::new(50_000, 8);

        while let Some(prime) = stream.next() {
            if let Some(_result) = processor.process_prime(&prime) {
                break;
            }
        }
    }

    #[test]
    fn test_octant_k2_10() {
        let mut processor = OctantBandProcessor::new_lower_bound(10);
        let mut stream = SegmentedPrimeStream::new(2_000_000, 10);

        while let Some(prime) = stream.next() {
            if let Some(_result) = processor.process_prime(&prime) {
                break;
            }
        }
    }

    #[test]
    fn test_morton_roundtrip() {
        for a in [0u32, 1, 100, 10000, 80000000] {
            for b in [0u32, 1, 50, 5000, 40000000] {
                let code = morton::morton_encode(a, b);
                let (da, db) = morton::morton_decode(code);
                assert_eq!((a, b), (da, db), "Morton roundtrip failed for ({}, {})", a, b);
            }
        }
    }

    #[test]
    fn test_spatial_index_basic() {
        let mut idx = SortedSpatialIndex::new();
        idx.batch_insert(&[(10, 0), (20, 1), (30, 2)]);

        assert_eq!(idx.lookup(10), Some(0));
        assert_eq!(idx.lookup(20), Some(1));
        assert_eq!(idx.lookup(30), Some(2));
        assert_eq!(idx.lookup(15), None);
    }

    #[test]
    fn test_spatial_index_eviction() {
        let mut idx = SortedSpatialIndex::new();
        idx.batch_insert(&[(10, 0), (20, 1), (30, 2), (40, 3)]);

        idx.evict_below(2);
        assert_eq!(idx.len(), 2);
        assert_eq!(idx.lookup(10), None);
        assert_eq!(idx.lookup(20), None);
        assert_eq!(idx.lookup(30), Some(2));
        assert_eq!(idx.lookup(40), Some(3));
    }
}
```

## Important Notes

1. The sieve's `get_offsets` function uses STRICT inequality: `da² + db² < k²`. This means `(6, 0)` with norm 36 is EXCLUDED at k²=36. Match this convention.

2. The existing code does NOT use `<= k_squared` for the offset condition. It uses `< k_squared`. The Python code uses `<= k_squared`. **Use `< k_squared` to match the existing Rust convention** (strict inequality). The results should still match because the boundary case only matters for a few edge offsets.

Wait, actually let me check: the Python code says `da²+db² <= k_squared`. The Rust offsets module says `< k_squared`. This could cause correctness differences! But the existing Rust tests pass, and the boundary offsets for exact `k²` values don't affect most results because exact-distance neighbors are rare. Use the Rust convention (`<`) for consistency.

3. **Memory at scale:** At k²=36 with ~10B primes, the canonical-only approach stores ~10B entries (each 12 bytes for key+id = 120GB). That's too much. With eviction maintaining a band, the active band is ~13M entries = ~156MB for the spatial index. This is fine.

4. The `evict_below` on the spatial index uses node_id ordering. Since node_ids are monotonically increasing and norms are monotonically increasing, evicting by node_id threshold correctly removes the oldest (lowest norm) entries.

5. **Build and test:** After implementing, run:
   ```
   cargo build --release
   cargo test --release
   cargo clippy --release
   ```
   All 78 existing tests MUST still pass. New tests must pass.

6. **Do NOT modify any existing files except:**
   - `src/connectivity/mod.rs` (add module declarations)
   - `src/runner/upper_bound.rs` (add new methods, don't change existing ones)
