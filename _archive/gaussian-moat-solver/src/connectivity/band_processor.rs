/// Band processor implementing Tsuchimura's band-region method for Gaussian prime moats.
///
/// This module implements the core connectivity engine that processes Gaussian primes
/// in ascending norm order while maintaining a sliding "band" of width k in norm-distance space.
use crate::math::{gaussian::GaussianPrime, offsets};
use rustc_hash::FxHashMap;

#[inline]
fn canonical(x: i32, y: i32) -> (i32, i32) {
    let ax = x.abs();
    let ay = y.abs();
    if ax >= ay { (ax, ay) } else { (ay, ax) }
}

/// Results returned when a moat is detected
#[derive(Debug, Clone)]
pub struct MoatResult {
    pub max_norm_reached: u64,
    pub max_distance_reached: f64,
    pub component_size: u64,
    pub total_primes: u64,
}

/// Statistics about the current band state
#[derive(Debug, Clone)]
pub struct BandStats {
    pub primes_processed: u64,
    pub band_size: usize,
    pub origin_component_size: u64,
    pub max_norm_in_origin: u64,
}

/// Simple union-find implementation for single-threaded use (no atomics)
struct SimpleUnionFind {
    parent: Vec<usize>,
    rank: Vec<u8>,
    next_id: usize,
}

impl SimpleUnionFind {
    fn new() -> Self {
        Self {
            parent: Vec::new(),
            rank: Vec::new(),
            next_id: 0,
        }
    }

    /// Allocate a new component ID
    fn make_set(&mut self) -> usize {
        let id = self.next_id;
        self.next_id += 1;

        // Expand vectors if needed
        if id >= self.parent.len() {
            self.parent.resize(id + 1, 0);
            self.rank.resize(id + 1, 0);
        }

        self.parent[id] = id;
        self.rank[id] = 0;
        id
    }

    /// Find root with path compression
    fn find(&mut self, x: usize) -> usize {
        if self.parent[x] != x {
            self.parent[x] = self.find(self.parent[x]); // Path compression
        }
        self.parent[x]
    }

    /// Union by rank, returns the new root
    fn union(&mut self, x: usize, y: usize) -> usize {
        let root_x = self.find(x);
        let root_y = self.find(y);

        if root_x == root_y {
            return root_x;
        }

        // Union by rank
        match self.rank[root_x].cmp(&self.rank[root_y]) {
            std::cmp::Ordering::Less => {
                self.parent[root_x] = root_y;
                root_y
            }
            std::cmp::Ordering::Greater => {
                self.parent[root_y] = root_x;
                root_x
            }
            std::cmp::Ordering::Equal => {
                self.parent[root_y] = root_x;
                self.rank[root_x] += 1;
                root_x
            }
        }
    }

    /// Check if two elements are in the same set
    fn same_set(&mut self, x: usize, y: usize) -> bool {
        self.find(x) == self.find(y)
    }
}

/// Band processor implementing Tsuchimura's sliding band algorithm
pub struct BandProcessor {
    k_squared: u64,
    k: f64, // sqrt(k_squared) for distance comparisons
    offsets: &'static [(i32, i32)],

    // Spatial index: canonical(a, b) -> component_id in union-find
    band: FxHashMap<(i32, i32), usize>,

    // Union-find for component tracking
    uf: SimpleUnionFind,

    // Track origin component
    origin_component: Option<usize>,
    max_norm_in_origin_component: u64,
    moat_threshold_norm: u64,

    // Upper-bound mode: virtual interior boundary
    upper_bound_mode: bool,
    boundary_distance_sq: u64,
    boundary_plus_k_sq: u64, // (D + k)^2 -- primes within this norm connect to virtual interior

    // Eviction tracking
    primes_since_eviction: usize,
    eviction_interval: usize, // adaptive with a floor of 4096

    // Stats
    total_primes_processed: u64,
    total_primes_evicted: u64,
}

impl BandProcessor {
    /// Create a new band processor with the given k_squared value
    pub fn new(k_squared: u64) -> Self {
        Self {
            k_squared,
            k: (k_squared as f64).sqrt(),
            offsets: offsets::get_offsets(k_squared),
            band: FxHashMap::default(),
            uf: SimpleUnionFind::new(),
            origin_component: None,
            max_norm_in_origin_component: 0,
            moat_threshold_norm: u64::MAX,
            upper_bound_mode: false,
            boundary_distance_sq: 0,
            boundary_plus_k_sq: 0,
            primes_since_eviction: 0,
            eviction_interval: 4096,
            total_primes_processed: 0,
            total_primes_evicted: 0,
        }
    }

    /// Create a new band processor for upper-bound variant
    /// All primes with distance <= boundary_distance + k are connected to origin
    pub fn new_upper_bound(k_squared: u64, boundary_distance: u64) -> Self {
        let k = (k_squared as f64).sqrt();
        let boundary_distance_sq = (boundary_distance as u128 * boundary_distance as u128).min(u64::MAX as u128) as u64;
        let boundary_plus_k = boundary_distance as f64 + k;
        let boundary_plus_k_sq = (boundary_plus_k * boundary_plus_k) as u64;

        let mut processor = Self {
            k_squared,
            k,
            offsets: offsets::get_offsets(k_squared),
            band: FxHashMap::default(),
            uf: SimpleUnionFind::new(),
            origin_component: None,
            max_norm_in_origin_component: 0,
            moat_threshold_norm: u64::MAX,
            upper_bound_mode: true,
            boundary_distance_sq,
            boundary_plus_k_sq,
            primes_since_eviction: 0,
            eviction_interval: 4096,
            total_primes_processed: 0,
            total_primes_evicted: 0,
        };

        // Create virtual origin component immediately
        processor.seed_virtual_origin();
        processor
    }

    /// Seed the virtual origin component for upper-bound mode
    fn seed_virtual_origin(&mut self) {
        if self.upper_bound_mode {
            self.origin_component = Some(self.uf.make_set());
        }
    }

    /// Force a prime to join the origin component (for virtual interior)
    pub fn force_join_origin(&mut self, prime_id: usize) {
        if let Some(origin_id) = self.origin_component {
            self.uf.union(prime_id, origin_id);
        }
    }

    /// Process a single Gaussian prime. Returns Some(result) if moat detected.
    pub fn process_prime(&mut self, prime: &GaussianPrime) -> Option<MoatResult> {
        let id = self.uf.make_set();

        // Add canonical representative to spatial index
        self.add_prime_to_band(prime, id);

        // Check neighbor offsets from canonical representative (a, b) only.
        // Canonicalization maps all D4 associates to one key, so we canonicalize
        // each neighbor query before band lookup.
        let mut connected_to_origin = false;

        let a = prime.a;
        let b = prime.b;

        let offsets = self.offsets;
        let prime_norm = prime.norm;
        for &(da, db) in offsets {
            let na = a + da;
            let nb = b + db;

            // Skip if neighbor position has higher norm than current prime.
            // Such primes haven't been added to the band yet (ascending norm order).
            let neighbor_norm = (na as i64 * na as i64 + nb as i64 * nb as i64) as u64;
            if neighbor_norm > prime_norm {
                continue;
            }

            let key = canonical(na, nb);

            if let Some(&neighbor_id) = self.band.get(&key) {
                if neighbor_id != id && !self.uf.same_set(id, neighbor_id) {
                    self.uf.union(id, neighbor_id);

                    // Check if this union connected us to the origin component
                    if !connected_to_origin {
                        if let Some(origin_id) = self.origin_component {
                            if self.uf.same_set(id, origin_id) {
                                connected_to_origin = true;
                            }
                        }
                    }
                }
            }
        }

        // Check if this prime IS the origin prime (1+i) - only in normal mode
        if prime.a == 1 && prime.b == 1 && !self.upper_bound_mode {
            self.origin_component = Some(id);
            self.update_origin_max_norm(prime.norm);
        }

        // In upper-bound mode: connect to origin if this prime is within
        // step-distance k of the virtual interior boundary at distance D.
        // The virtual interior assumes all primes at distance <= D are
        // connected and densely fill the disk. So any prime at distance
        // d where d <= D + k can step to a position inside the disk.
        // Condition: sqrt(norm) <= D + k, i.e. norm <= (D + k)^2
        if self.upper_bound_mode && !connected_to_origin {
            if prime.norm <= self.boundary_plus_k_sq {
                self.force_join_origin(id);
                connected_to_origin = true;
            }
        }

        // Update origin component's max norm if connected
        if let Some(origin_id) = self.origin_component {
            if connected_to_origin || self.uf.same_set(id, origin_id) {
                self.update_origin_max_norm(prime.norm);
            }
        }

        self.total_primes_processed += 1;

        // Periodic eviction
        self.primes_since_eviction += 1;
        if self.primes_since_eviction >= self.eviction_interval {
            self.evict(prime.norm);
            self.primes_since_eviction = 0;
            self.eviction_interval = self.band.len().max(4096);
        }

        // Progress logging
        if self.total_primes_processed % 10_000_000 == 0 {
            let stats = self.stats();
            eprintln!(
                "[band] primes={:.1}M norm={} band_size={} origin_max_norm={} origin_reached={:.1}",
                stats.primes_processed as f64 / 1e6,
                prime.norm,
                stats.band_size,
                stats.max_norm_in_origin,
                (stats.max_norm_in_origin as f64).sqrt()
            );
        }

        // Termination check
        if let Some(_origin_id) = self.origin_component {
            // If norm has moved past the cached moat threshold, the origin component
            // can no longer grow.
            if prime.norm > self.moat_threshold_norm {
                return Some(MoatResult {
                    max_norm_reached: self.max_norm_in_origin_component,
                    max_distance_reached: (self.max_norm_in_origin_component as f64).sqrt(),
                    component_size: 0, // We don't track exact size yet
                    total_primes: self.total_primes_processed,
                });
            }
        }

        None
    }

    /// Add canonical form of a prime to the spatial band.
    fn add_prime_to_band(&mut self, prime: &GaussianPrime, id: usize) {
        let key = canonical(prime.a, prime.b);
        self.band.entry(key).or_insert(id);
    }

    /// Evict primes outside the band
    fn evict(&mut self, current_norm: u64) {
        let current_distance = (current_norm as f64).sqrt();
        let evict_threshold_distance = current_distance - self.k;

        if evict_threshold_distance <= 0.0 {
            return;
        }

        let evict_threshold_norm = (evict_threshold_distance * evict_threshold_distance) as u64;

        let initial_size = self.band.len();

        // Remove primes outside the band
        self.band.retain(|&(a, b), _id| {
            let norm = (a as i64 * a as i64 + b as i64 * b as i64) as u64;
            norm >= evict_threshold_norm
        });

        self.total_primes_evicted += (initial_size - self.band.len()) as u64;
    }

    /// Update max norm in origin component and refresh moat threshold cache.
    fn update_origin_max_norm(&mut self, candidate_norm: u64) {
        if candidate_norm > self.max_norm_in_origin_component {
            self.max_norm_in_origin_component = candidate_norm;
            let threshold_distance = (self.max_norm_in_origin_component as f64).sqrt() + self.k;
            self.moat_threshold_norm = (threshold_distance * threshold_distance) as u64;
        }
    }

    /// Get current statistics
    pub fn stats(&self) -> BandStats {
        BandStats {
            primes_processed: self.total_primes_processed,
            band_size: self.band.len(),
            origin_component_size: 0, // Not implemented yet
            max_norm_in_origin: self.max_norm_in_origin_component,
        }
    }

    /// Get total number of primes evicted
    pub fn total_evicted(&self) -> u64 {
        self.total_primes_evicted
    }

    /// Check if origin component has been found
    pub fn has_origin_component(&self) -> bool {
        self.origin_component.is_some()
    }

    /// Get the current band size
    pub fn band_size(&self) -> usize {
        self.band.len()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_simple_union_find_basic() {
        let mut uf = SimpleUnionFind::new();

        let a = uf.make_set();
        let b = uf.make_set();
        let c = uf.make_set();

        assert_eq!(a, 0);
        assert_eq!(b, 1);
        assert_eq!(c, 2);

        assert!(!uf.same_set(a, b));

        let _root1 = uf.union(a, b);
        assert!(uf.same_set(a, b));

        let _root2 = uf.union(b, c);
        assert!(uf.same_set(a, c));
        assert!(uf.same_set(b, c));
    }

    #[test]
    fn test_simple_union_find_path_compression() {
        let mut uf = SimpleUnionFind::new();

        // Create a chain: 0 -> 1 -> 2 -> 3 -> 4
        let mut ids = Vec::new();
        for _ in 0..5 {
            ids.push(uf.make_set());
        }

        // Union them in sequence
        for i in 0..4 {
            uf.union(ids[i], ids[i + 1]);
        }

        // All should have the same root
        let root = uf.find(ids[0]);
        for &id in &ids {
            assert_eq!(uf.find(id), root);
        }
    }

    #[test]
    fn test_band_processor_creation() {
        let processor = BandProcessor::new(26);
        assert_eq!(processor.k_squared, 26);
        assert!((processor.k - 5.099).abs() < 0.1);
        assert_eq!(processor.band_size(), 0);
        assert!(!processor.has_origin_component());
    }

    #[test]
    fn test_origin_prime_detection() {
        let mut processor = BandProcessor::new(26);

        // The origin prime 1+i
        let origin = GaussianPrime::new(1, 1);
        let result = processor.process_prime(&origin);

        assert!(processor.has_origin_component());
        assert_eq!(processor.max_norm_in_origin_component, 2);
        assert!(result.is_none()); // No moat yet
    }

    #[test]
    fn test_band_eviction() {
        let mut processor = BandProcessor::new(26);

        // Add some primes to build up the band
        let primes = vec![
            GaussianPrime::new(1, 1), // norm = 2
            GaussianPrime::new(2, 1), // norm = 5
            GaussianPrime::new(3, 0), // norm = 9
            GaussianPrime::new(3, 2), // norm = 13
        ];

        for prime in &primes {
            processor.process_prime(prime);
        }

        assert!(processor.band_size() > 0);

        // Force eviction with a high norm prime
        let high_norm_prime = GaussianPrime::new(100, 0); // norm = 10000

        // Set eviction counter to trigger
        processor.primes_since_eviction = processor.eviction_interval;
        processor.process_prime(&high_norm_prime);

        // Should have evicted earlier primes
        assert!(processor.total_evicted() > 0);
    }

    #[test]
    fn test_neighbor_connectivity() {
        let mut processor = BandProcessor::new(26);

        // Add origin
        let origin = GaussianPrime::new(1, 1);
        processor.process_prime(&origin);

        // Add a nearby prime (should connect)
        let neighbor = GaussianPrime::new(2, 1); // distance^2 = 2 < 26
        processor.process_prime(&neighbor);

        // Both should be in origin component
        assert_eq!(processor.max_norm_in_origin_component, 5);
    }

    #[test]
    fn test_first_quadrant_associates() {
        let mut processor = BandProcessor::new(26);

        let prime = GaussianPrime::new(3, 2);
        let id = processor.uf.make_set();
        processor.add_prime_to_band(&prime, id);

        // Canonical key only: (max(|3|,|2|), min(|3|,|2|)) = (3,2)
        assert!(processor.band.contains_key(&(3, 2)));
        assert_eq!(processor.band.len(), 1);
    }

    #[test]
    fn test_diagonal_prime_associates() {
        let mut processor = BandProcessor::new(26);

        let prime = GaussianPrime::new(3, 3);
        let id = processor.uf.make_set();
        processor.add_prime_to_band(&prime, id);

        // Diagonal prime canonical key is still (3,3)
        assert!(processor.band.contains_key(&(3, 3)));
        assert_eq!(processor.band.len(), 1);
    }

    #[test]
    fn test_stats() {
        let mut processor = BandProcessor::new(26);

        let origin = GaussianPrime::new(1, 1);
        processor.process_prime(&origin);

        let stats = processor.stats();
        assert_eq!(stats.primes_processed, 1);
        assert_eq!(stats.max_norm_in_origin, 2);
        assert!(stats.band_size > 0);
    }

    #[test]
    fn test_moat_detection_logic() {
        let mut processor = BandProcessor::new(20); // Use supported k_squared value

        // Add origin
        let origin = GaussianPrime::new(1, 1);
        processor.process_prime(&origin);

        // Add a distant prime that should trigger moat detection
        let distant = GaussianPrime::new(20, 0); // norm = 400, distance = 20
                                                 // With k = sqrt(20) ≈ 4.47, if origin max distance is sqrt(2) ≈ 1.4,
                                                 // then 20 - 1.4 > 4.47, so moat should be detected

        let result = processor.process_prime(&distant);
        assert!(result.is_some());

        let moat = result.unwrap();
        assert_eq!(moat.max_norm_reached, 2);
        assert_eq!(moat.total_primes, 2);
    }

    #[test]
    fn test_no_panic_with_small_norms() {
        let mut processor = BandProcessor::new(26);

        // Test with various small primes to ensure no panics
        let primes = vec![
            GaussianPrime::new(1, 1),
            GaussianPrime::new(1, 2),
            GaussianPrime::new(2, 1),
            GaussianPrime::new(2, 0),
            GaussianPrime::new(0, 2),
            GaussianPrime::new(3, 0),
        ];

        for prime in &primes {
            processor.process_prime(prime);
        }

        // Should complete without panic
        assert!(processor.total_primes_processed > 0);
    }
}
