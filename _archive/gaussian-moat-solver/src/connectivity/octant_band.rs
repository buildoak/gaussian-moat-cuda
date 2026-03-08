use crate::connectivity::band_processor::{BandStats, MoatResult};
use crate::connectivity::bloom::BloomFilter;
use crate::connectivity::morton;
use crate::connectivity::sorted_spatial::SortedSpatialIndex;
use crate::math::gaussian::GaussianPrime;

/// Canonicalize coordinates to first octant.
#[inline]
fn canonical(x: i32, y: i32) -> (i32, i32) {
    let ax = x.abs();
    let ay = y.abs();
    if ax >= ay { (ax, ay) } else { (ay, ax) }
}

/// Generate full-plane offsets with non-strict inequality (da² + db² <= k²).
/// This matches the Python reference convention, which differs from the Rust
/// offsets module (strict < k²). Required for Tsuchimura-compatible results.
fn full_plane_offsets_inclusive(k_squared: u64) -> Vec<(i32, i32)> {
    let mut offsets = Vec::new();
    let limit = (k_squared as f64).sqrt() as i32 + 1;
    for da in -limit..=limit {
        for db in -limit..=limit {
            let norm = (da as i64 * da as i64 + db as i64 * db as i64) as u64;
            if norm > 0 && norm <= k_squared {
                offsets.push((da, db));
            }
        }
    }
    offsets.sort_unstable();
    offsets
}

pub struct OctantBandProcessor {
    k_squared: u64,
    k: f64,

    // Precomputed offsets (full plane, from offsets module)
    full_offsets: Vec<(i32, i32)>,

    // Spatial index (Morton-encoded, sorted)
    spatial: SortedSpatialIndex,
    bloom: BloomFilter,
    bloom_inserts_since_rebuild: u32,

    // Union-find arrays (SoA for cache)
    uf_parent: Vec<u32>,
    uf_rank: Vec<u8>,
    uf_size: Vec<u32>,

    // Node data (SoA)
    node_a: Vec<i32>,
    node_b: Vec<i32>,
    node_norm: Vec<u64>,

    // Eviction
    evict_ptr: u32, // nodes with id < evict_ptr have been evicted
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

impl OctantBandProcessor {
    /// Create in upper-bound mode (virtual interior at boundary_distance).
    pub fn new(k_squared: u64, boundary_distance: u64) -> Self {
        let k = (k_squared as f64).sqrt();
        let boundary_plus_k = boundary_distance.saturating_add(k.ceil() as u64);
        let boundary_plus_k_sq = ((boundary_plus_k as u128) * (boundary_plus_k as u128))
            .min(u64::MAX as u128) as u64;
        let full_offsets = full_plane_offsets_inclusive(k_squared);

        let initial_cap = 1_000_000;

        let mut processor = Self {
            k_squared,
            k,
            full_offsets,
            spatial: SortedSpatialIndex::new(),
            bloom: BloomFilter::new(13_000_000, 0.05),
            bloom_inserts_since_rebuild: 0,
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

    /// For lower-bound/full sweep mode (start from norm 0).
    pub fn new_lower_bound(k_squared: u64) -> Self {
        Self::new(k_squared, 0)
    }

    /// Process a single Gaussian prime. Returns Some(MoatResult) when origin trapped.
    pub fn process_prime(&mut self, prime: &GaussianPrime) -> Option<MoatResult> {
        self.total_primes_processed += 1;
        debug_assert!(self.k_squared > 0);
        debug_assert!(!self.upper_bound_mode || self.boundary_distance > 0);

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
        self.spatial.insert(morton_key, node_id);
        self.bloom.insert(morton_key);
        self.bloom_inserts_since_rebuild = self.bloom_inserts_since_rebuild.saturating_add(1);

        // 3. Check neighbors by walking full-plane offsets from canonical point.
        // D4 associates are redundant under canonicalization and D4-invariant offsets.
        let band_min_norm = self.min_active_norm();
        let max_norm = prime.norm;
        let evict_ptr = self.evict_ptr;
        for i in 0..self.full_offsets.len() {
            let (da, db) = self.full_offsets[i];
            let nx = ca + da;
            let ny = cb + db;
            let (cnx, cny) = canonical(nx, ny);

            // Norm pruning.
            let neighbor_norm = cnx as u64 * cnx as u64 + cny as u64 * cny as u64;
            if neighbor_norm < band_min_norm || neighbor_norm > max_norm {
                continue;
            }

            let key = morton::morton_encode(cnx as u32, cny as u32);
            if key == morton_key {
                continue;
            }

            // Bloom filter pre-check: skip most misses.
            if !self.bloom.maybe_contains(key) {
                continue;
            }

            // Hash map lookup.
            if let Some(neighbor_id) = self.spatial.lookup(key) {
                if neighbor_id != node_id && neighbor_id >= evict_ptr {
                    self.union(node_id, neighbor_id);
                }
            }
        }

        // 4. Origin handling
        if self.upper_bound_mode {
            if prime.norm < self.boundary_plus_k_sq {
                self.force_join_origin(node_id);
            }
        } else if prime.a == 1 && prime.b == 1 && self.origin_node_id.is_none() {
            self.origin_node_id = Some(node_id);
            self.origin_root_id = Some(node_id);
        }

        // 5. Update origin tracking
        self.update_origin_tracking(node_id, prime);

        // 6. Eviction
        self.evict(prime.norm);

        // 7. Check moat condition: origin is trapped when we've moved past
        // the moat threshold without any new primes joining the origin component.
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

    #[inline]
    fn min_active_norm(&self) -> u64 {
        if (self.evict_ptr as usize) < self.node_norm.len() {
            self.node_norm[self.evict_ptr as usize]
        } else {
            0
        }
    }

}

impl OctantBandProcessor {
    fn seed_virtual_origin(&mut self) {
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

            let current_origin_root = self.find(origin_root);
            self.origin_root_id = Some(current_origin_root);

            let node_root = self.find(node_id);
            if node_root == current_origin_root {
                if prime.norm > self.max_norm_in_origin {
                    self.max_norm_in_origin = prime.norm;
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
        let min_radius = (current_norm as f64).sqrt() - self.k;
        if min_radius <= 0.0 {
            return;
        }
        let min_norm = (min_radius * min_radius) as u64;

        while (self.evict_ptr as usize) < self.node_norm.len()
            && self.node_norm[self.evict_ptr as usize] < min_norm
        {
            self.evict_ptr += 1;
        }

        // Periodically compact spatial index
        if self.evict_ptr > 0 && self.evict_ptr % 100_000 == 0 {
            self.spatial.evict_below(self.evict_ptr);
            if self.bloom_inserts_since_rebuild > 0 {
                self.rebuild_bloom();
            }
        }

        // Check if origin root has been evicted past.
        // If the origin root node_id is below evict_ptr, we need to refresh
        // it. The UF structure is still valid — find() still works because
        // parent pointers are unchanged. But we need to ensure the root
        // itself hasn't been evicted. If it has, the component still exists
        // through other members, so we just need to track via moat threshold.
        if let Some(origin_root) = self.origin_root_id {
            let current_root = self.find(origin_root);
            self.origin_root_id = Some(current_root);
            // Origin is only truly trapped when moat threshold is exceeded,
            // not when the root node happens to be evicted.
            // If ALL nodes in the origin component are below evict_ptr,
            // then the component is trapped. We detect this via
            // moat_threshold_norm: if current_norm > moat_threshold_norm,
            // no new primes have joined the origin component recently.
        }
    }

    fn rebuild_bloom(&mut self) {
        self.bloom.clear();
        {
            let bloom = &mut self.bloom;
            for &key in self.spatial.keys() {
                bloom.insert(key);
            }
        }
        self.bloom_inserts_since_rebuild = 0;
    }

    fn origin_component_size(&self) -> u64 {
        if self.origin_root_evicted {
            return 0;
        }
        if let Some(origin_root) = self.origin_root_id {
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

#[cfg(test)]
mod tests {
    use super::*;
    use crate::sieve::prime_stream::SegmentedPrimeStream;

    fn run_full_sweep(k_squared: u64, max_norm: u64) -> (bool, i32, i32, f64, u64) {
        let mut processor = OctantBandProcessor::new_lower_bound(k_squared);
        let mut stream = SegmentedPrimeStream::new(max_norm, k_squared);

        let farthest_a = 0i32;
        let farthest_b = 0i32;

        while let Some(prime) = stream.next() {
            if let Some(result) = processor.process_prime(&prime) {
                return (
                    true,
                    farthest_a,
                    farthest_b,
                    result.max_distance_reached,
                    result.component_size,
                );
            }
        }

        let stats = processor.stats();
        (false, farthest_a, farthest_b, 0.0, stats.origin_component_size)
    }

    #[test]
    fn test_octant_k2_2() {
        let mut processor = OctantBandProcessor::new_lower_bound(2);
        let mut stream = SegmentedPrimeStream::new(50_000, 2);

        let mut trapped = false;
        while let Some(prime) = stream.next() {
            if let Some(_result) = processor.process_prime(&prime) {
                trapped = true;
                break;
            }
        }

        assert!(trapped, "Should find moat for k²=2");
    }

    #[test]
    fn test_octant_k2_4_values() {
        // Expected: farthest (42, 17), distance ~45.310, component 92
        let mut processor = OctantBandProcessor::new_lower_bound(4);
        let mut stream = SegmentedPrimeStream::new(50_000, 4);

        let mut result_opt = None;
        while let Some(prime) = stream.next() {
            if let Some(result) = processor.process_prime(&prime) {
                result_opt = Some(result);
                break;
            }
        }

        let result = result_opt.expect("Should find moat for k²=4");
        assert!(
            (result.max_distance_reached - 45.310).abs() < 0.01,
            "Expected distance ~45.310, got {:.3}",
            result.max_distance_reached
        );
        assert_eq!(
            result.component_size, 92,
            "Expected component size 92, got {}",
            result.component_size
        );
    }

    #[test]
    fn test_octant_k2_8_values() {
        // Expected: farthest (84, 41), distance ~93.472, component 380
        let mut processor = OctantBandProcessor::new_lower_bound(8);
        let mut stream = SegmentedPrimeStream::new(50_000, 8);

        let mut result_opt = None;
        while let Some(prime) = stream.next() {
            if let Some(result) = processor.process_prime(&prime) {
                result_opt = Some(result);
                break;
            }
        }

        let result = result_opt.expect("Should find moat for k²=8");
        assert!(
            (result.max_distance_reached - 93.472).abs() < 0.01,
            "Expected distance ~93.472, got {:.3}",
            result.max_distance_reached
        );
        assert_eq!(
            result.component_size, 380,
            "Expected component size 380, got {}",
            result.component_size
        );
    }

    #[test]
    fn test_octant_k2_10_values() {
        // Expected: farthest (976, 311), distance ~1024.352, component 31221
        let mut processor = OctantBandProcessor::new_lower_bound(10);
        let mut stream = SegmentedPrimeStream::new(2_000_000, 10);

        let mut result_opt = None;
        while let Some(prime) = stream.next() {
            if let Some(result) = processor.process_prime(&prime) {
                result_opt = Some(result);
                break;
            }
        }

        let result = result_opt.expect("Should find moat for k²=10");
        assert!(
            (result.max_distance_reached - 1024.352).abs() < 0.01,
            "Expected distance ~1024.352, got {:.3}",
            result.max_distance_reached
        );
        assert_eq!(
            result.component_size, 31221,
            "Expected component size 31221, got {}",
            result.component_size
        );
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

    #[test]
    fn test_run_full_sweep_smoke() {
        let (moat_found, _, _, _, _) = run_full_sweep(4, 20_000);
        let _ = moat_found;
    }

    #[test]
    fn test_octant_k2_2_values() {
        // Expected: farthest (11, 4), distance ~11.705, component 14
        let mut processor = OctantBandProcessor::new_lower_bound(2);
        let mut stream = SegmentedPrimeStream::new(50_000, 2);

        let mut result_opt = None;
        while let Some(prime) = stream.next() {
            if let Some(result) = processor.process_prime(&prime) {
                result_opt = Some(result);
                break;
            }
        }

        let result = result_opt.expect("Should find moat for k²=2");
        assert!(
            (result.max_distance_reached - 11.705).abs() < 0.01,
            "Expected distance ~11.705, got {:.3}",
            result.max_distance_reached
        );
        assert_eq!(
            result.component_size, 14,
            "Expected component size 14, got {}",
            result.component_size
        );
    }

    #[test]
    fn test_connectivity_first_primes_k2_2() {
        // For k²=2, k=sqrt(2)~1.414
        // Offsets with da²+db²<2: only (1,0) (norm=1) in octant
        // Full plane: (1,0),(-1,0),(0,1),(0,-1) = 4 offsets
        // First primes: (1,1) norm=2
        // Next: (2,1) norm=5 — distance from (1,1) = sqrt((2-1)²+(1-1)²) = 1 < sqrt(2), so connected
        // Next: (3,0) norm=9 inert — distance from (2,1) = sqrt(1+1) = sqrt(2), but strict < means NOT connected

        let mut processor = OctantBandProcessor::new_lower_bound(2);

        // Process (1,1)
        let p1 = GaussianPrime::new(1, 1);
        let r = processor.process_prime(&p1);
        assert!(r.is_none());
        assert_eq!(processor.origin_component_size(), 1);
        eprintln!("After (1,1): origin_size={}", processor.origin_component_size());

        // Process (2,1)
        let p2 = GaussianPrime::new(2, 1);
        let r = processor.process_prime(&p2);
        assert!(r.is_none());
        let size = processor.origin_component_size();
        eprintln!("After (2,1): origin_size={}", size);
        assert!(size >= 2, "Expected (2,1) to connect to (1,1), got size {}", size);
    }
}
