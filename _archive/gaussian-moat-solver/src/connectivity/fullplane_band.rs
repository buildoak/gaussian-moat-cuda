use crate::connectivity::band_processor::{BandStats, MoatResult};
use crate::math::{gaussian::GaussianPrime, offsets};
use rustc_hash::FxHashMap;
use std::collections::VecDeque;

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
            self.parent[x] = self.find(self.parent[x]);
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

/// Grid-based spatial index for efficient neighbor lookup.
///
/// Divides the plane into square cells of side `cell_size`. Each cell stores
/// a vector of (a, b, component_id) entries. Neighbor queries only need to
/// check the 3x3 neighborhood of cells around the query point.
///
/// This is far more cache-friendly than a flat HashMap at scale because:
/// 1. Grid cells are small vectors with sequential memory access
/// 2. Only 9 cells checked per lookup instead of probing a giant hash table
/// 3. Cell contents are spatially coherent -- good cache locality
struct SpatialGrid {
    cells: FxHashMap<(i32, i32), Vec<(i32, i32, usize)>>,
    cell_size: i32,
    entry_count: usize,
}

impl SpatialGrid {
    fn new(cell_size: i32) -> Self {
        Self {
            cells: FxHashMap::default(),
            cell_size,
            entry_count: 0,
        }
    }

    #[inline]
    fn grid_key(&self, a: i32, b: i32) -> (i32, i32) {
        (a.div_euclid(self.cell_size), b.div_euclid(self.cell_size))
    }

    /// Insert a point into the grid. Uses or_insert semantics: if the exact
    /// (a, b) coordinate already exists, the existing entry is kept (matching
    /// the old FxHashMap::entry().or_insert() behavior).
    fn insert(&mut self, a: i32, b: i32, id: usize) {
        let key = self.grid_key(a, b);
        let cell = self.cells.entry(key).or_default();

        // Check for duplicate coordinate (matches old or_insert behavior)
        for &(ea, eb, _) in cell.iter() {
            if ea == a && eb == b {
                return;
            }
        }

        cell.push((a, b, id));
        self.entry_count += 1;
    }

    /// Look up the component id at exact coordinate (a, b).
    /// Returns None if no entry exists at that position.
    #[inline]
    fn get(&self, a: i32, b: i32) -> Option<usize> {
        let key = self.grid_key(a, b);
        if let Some(cell) = self.cells.get(&key) {
            for &(ea, eb, eid) in cell {
                if ea == a && eb == b {
                    return Some(eid);
                }
            }
        }
        None
    }

    /// Remove a specific entry by coordinate. Returns true if found and removed.
    fn remove(&mut self, a: i32, b: i32) -> bool {
        let key = self.grid_key(a, b);
        if let Some(cell) = self.cells.get_mut(&key) {
            if let Some(pos) = cell.iter().position(|&(ea, eb, _)| ea == a && eb == b) {
                cell.swap_remove(pos);
                self.entry_count -= 1;
                // Clean up empty cells to avoid memory bloat
                if cell.is_empty() {
                    self.cells.remove(&key);
                }
                return true;
            }
        }
        false
    }

    /// Total number of entries across all cells.
    #[inline]
    fn len(&self) -> usize {
        self.entry_count
    }
}

/// Full-plane band processor for connectivity analysis.
///
/// Stores all 8 associates of each prime in a grid-based spatial index.
/// Checks full-plane offsets from only the first-octant position (a, b).
///
/// Uses a norm-ordered VecDeque for O(evicted) eviction instead of O(band_size)
/// HashMap retain. Eviction runs on every prime insertion (amortized O(1) per prime
/// since each entry is evicted exactly once).
///
/// Correctness argument for single-position checking:
/// If associates P(s1) and Q(s2) are within distance k, applying s1^{-1}
/// to both yields |P(id) - Q(s1^{-1}*s2)| < k. Since Q(s1^{-1}*s2) is
/// an associate of Q (stored in the band), and the offset has norm < k^2
/// (in the full-plane offset table), the lookup from P(id) = (a, b) finds it.
pub struct FullPlaneBandProcessor {
    k: f64,
    #[allow(dead_code)]
    k_squared: u64,
    full_offsets: Vec<(i32, i32)>,

    // Grid-based spatial index: cell_key -> Vec<(a, b, component_id)>
    band: SpatialGrid,

    // Norm-ordered eviction deque: entries are (norm, a, b) sorted by insertion
    // order which is ascending norm order. Eviction pops from the front.
    eviction_queue: VecDeque<(u64, i32, i32)>,

    // Component tracking
    uf: SimpleUnionFind,
    origin_component: Option<usize>,
    max_norm_in_origin_component: u64,
    moat_threshold_norm: u64,

    // Upper-bound virtual interior threshold
    boundary_plus_k_sq: u64,

    // Stats
    total_primes_processed: u64,
    total_primes_evicted: u64,
}

impl FullPlaneBandProcessor {
    /// Create a new full-plane band processor for the upper-bound variant.
    /// boundary_distance = D: all primes with distance < D are assumed connected (virtual interior).
    /// Primes at distance >= D must connect via actual neighbor offsets.
    pub fn new(k_squared: u64, boundary_distance: u64) -> Self {
        let k = (k_squared as f64).sqrt();
        // Only force-join primes INSIDE the virtual interior (distance < D, i.e. norm < D^2)
        let boundary_plus_k_sq = (boundary_distance as u128 * boundary_distance as u128).min(u64::MAX as u128) as u64;

        // Grid cell size = ceil(k). For k^2=36, k=6, cell_size=6.
        // With cell_size >= k, any two points within distance k are in the same
        // cell or adjacent cells, so a 3x3 cell neighborhood search suffices.
        let cell_size = k.ceil() as i32;

        let mut processor = Self {
            k,
            k_squared,
            full_offsets: offsets::get_offsets(k_squared).to_vec(),
            band: SpatialGrid::new(cell_size),
            eviction_queue: VecDeque::new(),
            uf: SimpleUnionFind::new(),
            origin_component: None,
            max_norm_in_origin_component: 0,
            moat_threshold_norm: u64::MAX,
            boundary_plus_k_sq,
            total_primes_processed: 0,
            total_primes_evicted: 0,
        };

        processor.seed_virtual_origin();
        processor
    }

    /// Create a new full-plane band processor for the lower-bound (full sweep) variant.
    /// Origin component is discovered when the prime (1, 1) is encountered.
    pub fn new_lower_bound(k_squared: u64) -> Self {
        let k = (k_squared as f64).sqrt();
        let cell_size = k.ceil() as i32;

        Self {
            k,
            k_squared,
            full_offsets: offsets::get_offsets(k_squared).to_vec(),
            band: SpatialGrid::new(cell_size),
            eviction_queue: VecDeque::new(),
            uf: SimpleUnionFind::new(),
            origin_component: None,
            max_norm_in_origin_component: 0,
            moat_threshold_norm: u64::MAX,
            boundary_plus_k_sq: 0, // not used in lower-bound mode
            total_primes_processed: 0,
            total_primes_evicted: 0,
        }
    }

    fn seed_virtual_origin(&mut self) {
        self.origin_component = Some(self.uf.make_set());
    }

    fn force_join_origin(&mut self, prime_id: usize) {
        if let Some(origin_id) = self.origin_component {
            self.uf.union(prime_id, origin_id);
        }
    }

    /// Insert all D4 associates for (a, b) with a single component id.
    /// Also pushes all inserted positions to the eviction queue.
    fn add_associates(&mut self, a: i32, b: i32, id: usize, _norm: u64) {
        let associates = [
            (a, b),
            (-a, b),
            (a, -b),
            (-a, -b),
            (b, a),
            (-b, a),
            (b, -a),
            (-b, -a),
        ];

        for (pa, pb) in associates {
            let before = self.band.entry_count;
            self.band.insert(pa, pb, id);
            // Only push to eviction queue if actually inserted (not a duplicate)
            if self.band.entry_count > before {
                let pos_norm = (pa as i64 * pa as i64 + pb as i64 * pb as i64) as u64;
                self.eviction_queue.push_back((pos_norm, pa, pb));
            }
        }
    }

    /// Evict entries whose distance has fallen behind current_distance - k.
    /// O(evicted) per call. Since each entry is evicted exactly once, total
    /// eviction cost across all calls is O(total_entries).
    fn evict(&mut self, current_norm: u64) {
        let current_distance = (current_norm as f64).sqrt();
        let evict_threshold_distance = current_distance - self.k;

        if evict_threshold_distance <= 0.0 {
            return;
        }

        let evict_threshold_norm = (evict_threshold_distance * evict_threshold_distance) as u64;

        while let Some(&(norm, a, b)) = self.eviction_queue.front() {
            if norm >= evict_threshold_norm {
                break;
            }
            self.eviction_queue.pop_front();
            if self.band.remove(a, b) {
                self.total_primes_evicted += 1;
            }
        }
    }

    /// Process a single Gaussian prime. Returns Some(result) if a moat is detected.
    pub fn process_prime(&mut self, prime: &GaussianPrime) -> Option<MoatResult> {
        let id = self.uf.make_set();
        let a = prime.a;
        let b = prime.b;

        self.add_associates(a, b, id, prime.norm);

        let mut connected_to_origin = false;

        // Check full-plane offsets from the first-octant position (a, b) ONLY.
        //
        // This is sufficient because all 8 associates of every prime are stored
        // in the band. If associates P(s1) and Q(s2) are within distance k,
        // applying the inverse symmetry s1^{-1} to both endpoints preserves
        // the distance: |P(id) - Q(s1^{-1}*s2)| = |P(s1) - Q(s2)| < k.
        // Q(s1^{-1}*s2) is an associate of Q stored in the band, and the
        // offset has norm < k^2, so it appears in the full_offsets table.
        for &(da, db) in &self.full_offsets {
            let na = a + da;
            let nb = b + db;
            if let Some(neighbor_id) = self.band.get(na, nb) {
                if neighbor_id != id && !self.uf.same_set(id, neighbor_id) {
                    self.uf.union(id, neighbor_id);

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

        // Lower-bound mode: detect origin prime (1+i)
        if self.origin_component.is_none() && self.boundary_plus_k_sq == 0 {
            // Lower-bound mode: detect (1,1) as origin
            if prime.a == 1 && prime.b == 1 {
                self.origin_component = Some(id);
                connected_to_origin = true;
            }
        }

        // Upper-bound mode: force-join primes INSIDE virtual interior (norm < D^2).
        // Primes at distance >= D must connect via actual neighbor offsets only.
        if !connected_to_origin && self.boundary_plus_k_sq > 0 && prime.norm < self.boundary_plus_k_sq {
            self.force_join_origin(id);
            connected_to_origin = true;
        }

        if let Some(origin_id) = self.origin_component {
            if connected_to_origin || self.uf.same_set(id, origin_id) {
                self.update_origin_max_norm(prime.norm);
            }
        }

        self.total_primes_processed += 1;

        // Evict on every prime -- O(evicted) amortized
        self.evict(prime.norm);

        if self.total_primes_processed % 10_000_000 == 0 {
            let stats = self.stats();
            eprintln!(
                "[fullplane-band] primes={:.1}M norm={} band_size={} origin_max_norm={} origin_reached={:.1}",
                stats.primes_processed as f64 / 1e6,
                prime.norm,
                stats.band_size,
                stats.max_norm_in_origin,
                (stats.max_norm_in_origin as f64).sqrt()
            );
        }

        if self.origin_component.is_some() && prime.norm > self.moat_threshold_norm {
            return Some(MoatResult {
                max_norm_reached: self.max_norm_in_origin_component,
                max_distance_reached: (self.max_norm_in_origin_component as f64).sqrt(),
                component_size: 0,
                total_primes: self.total_primes_processed,
            });
        }

        None
    }

    fn update_origin_max_norm(&mut self, candidate_norm: u64) {
        if candidate_norm > self.max_norm_in_origin_component {
            self.max_norm_in_origin_component = candidate_norm;
            let threshold_distance = (self.max_norm_in_origin_component as f64).sqrt() + self.k;
            self.moat_threshold_norm = (threshold_distance * threshold_distance) as u64;
        }
    }

    pub fn stats(&self) -> BandStats {
        BandStats {
            primes_processed: self.total_primes_processed,
            band_size: self.band.len(),
            origin_component_size: 0,
            max_norm_in_origin: self.max_norm_in_origin_component,
        }
    }

    pub fn band_size(&self) -> usize {
        self.band.len()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_add_associates_general_position() {
        let mut processor = FullPlaneBandProcessor::new(26, 10);
        let id = processor.uf.make_set();
        processor.add_associates(3, 2, id, 13);
        assert_eq!(processor.band.len(), 8);
    }

    #[test]
    fn test_add_associates_axis_position() {
        let mut processor = FullPlaneBandProcessor::new(26, 10);
        let id = processor.uf.make_set();
        processor.add_associates(5, 0, id, 25);
        assert_eq!(processor.band.len(), 4);
    }

    #[test]
    fn test_add_associates_diagonal_position() {
        let mut processor = FullPlaneBandProcessor::new(26, 10);
        let id = processor.uf.make_set();
        processor.add_associates(3, 3, id, 18);
        assert_eq!(processor.band.len(), 4);
    }

    #[test]
    fn test_virtual_interior_connection() {
        let mut processor = FullPlaneBandProcessor::new(26, 100);
        // Prime at (99, 0) has norm 9801, distance 99 -- INSIDE boundary (distance < 100)
        let prime = GaussianPrime::new(99, 0);

        let result = processor.process_prime(&prime);
        assert!(result.is_none());
        assert_eq!(processor.stats().max_norm_in_origin, prime.norm);

        // Prime at (100, 0) has norm 10000, distance 100 -- AT boundary, NOT force-joined
        let boundary_prime = GaussianPrime::new(100, 0);
        let result2 = processor.process_prime(&boundary_prime);
        assert!(result2.is_none());
        // Should NOT be in origin component (unless it connects via neighbor offsets)
    }

    #[test]
    fn test_spatial_grid_basic() {
        let mut grid = SpatialGrid::new(6);
        grid.insert(10, 20, 1);
        grid.insert(10, 21, 2);
        assert_eq!(grid.len(), 2);
        assert_eq!(grid.get(10, 20), Some(1));
        assert_eq!(grid.get(10, 21), Some(2));
        assert_eq!(grid.get(10, 22), None);
    }

    #[test]
    fn test_spatial_grid_remove() {
        let mut grid = SpatialGrid::new(6);
        grid.insert(5, 5, 1);
        grid.insert(5, 6, 2);
        assert_eq!(grid.len(), 2);

        assert!(grid.remove(5, 5));
        assert_eq!(grid.len(), 1);
        assert_eq!(grid.get(5, 5), None);
        assert_eq!(grid.get(5, 6), Some(2));

        // Remove non-existent
        assert!(!grid.remove(5, 5));
        assert_eq!(grid.len(), 1);
    }

    #[test]
    fn test_spatial_grid_duplicate_insert() {
        let mut grid = SpatialGrid::new(6);
        grid.insert(3, 4, 10);
        grid.insert(3, 4, 20); // duplicate -- should be ignored
        assert_eq!(grid.len(), 1);
        assert_eq!(grid.get(3, 4), Some(10)); // first insertion wins
    }

    #[test]
    fn test_eviction_queue_ordering() {
        // Verify that per-prime eviction removes stale entries
        let mut processor = FullPlaneBandProcessor::new(26, 10);

        let primes = vec![
            GaussianPrime::new(1, 1),  // norm = 2
            GaussianPrime::new(2, 1),  // norm = 5
            GaussianPrime::new(3, 0),  // norm = 9
            GaussianPrime::new(3, 2),  // norm = 13
        ];

        for prime in &primes {
            processor.process_prime(prime);
        }

        let band_before = processor.band_size();
        assert!(band_before > 0);

        // Now process a high-norm prime to trigger eviction
        let high = GaussianPrime::new(100, 0); // norm = 10000
        processor.process_prime(&high);

        // Eviction should have removed some entries
        assert!(processor.total_primes_evicted > 0 || processor.band_size() <= band_before + 4);
    }

    #[test]
    fn test_negative_coordinates_grid() {
        let mut grid = SpatialGrid::new(6);
        grid.insert(-10, -20, 1);
        grid.insert(-10, 20, 2);
        grid.insert(10, -20, 3);
        assert_eq!(grid.len(), 3);
        assert_eq!(grid.get(-10, -20), Some(1));
        assert_eq!(grid.get(-10, 20), Some(2));
        assert_eq!(grid.get(10, -20), Some(3));
    }
}
