use std::collections::{HashMap, HashSet};

use super::prime_stream::GaussianPrime;
use super::tsuchimura_bfs::TsuchimuraResult;

const EVICTED_COMPONENT_ID: usize = usize::MAX;

#[derive(Clone, Debug)]
struct BandPrime {
    a: i32,
    b: i32,
    norm: u64,
    component_id: usize,
}

#[derive(Default)]
struct SpatialGrid {
    cell_size: i32,
    cells: HashMap<(i32, i32), Vec<usize>>,
    primes: Vec<BandPrime>,
    free_slots: Vec<usize>,
}

impl SpatialGrid {
    fn new(step_size: f64) -> Self {
        Self {
            cell_size: (step_size.floor() as i32).max(1),
            cells: HashMap::new(),
            primes: Vec::new(),
            free_slots: Vec::new(),
        }
    }

    #[inline]
    fn cell_coords(&self, a: i32, b: i32) -> (i32, i32) {
        (a / self.cell_size, b / self.cell_size)
    }

    fn insert(&mut self, prime: BandPrime) {
        let cell = self.cell_coords(prime.a, prime.b);
        let idx = if let Some(idx) = self.free_slots.pop() {
            self.primes[idx] = prime;
            idx
        } else {
            let idx = self.primes.len();
            self.primes.push(prime);
            idx
        };
        self.cells.entry(cell).or_default().push(idx);
    }
}

/// Tsuchimura's banded arborescence algorithm in the first octant,
/// using a spatial grid for neighborhood lookup.
pub struct TsuchimuraBfsV2 {
    step_size: f64,
    step_size_sq: u64,
    spatial_grid: SpatialGrid,

    // Union-find style parent pointers, with the constraint that each merge
    // points old roots to the newly added prime.
    roots: Vec<usize>,
    component_sizes: Vec<usize>,

    // Per-prime metadata by component id.
    norms: Vec<u64>,
    coords: Vec<(i32, i32)>,
    free_slots: Vec<usize>,

    origin_component: Option<usize>,
    origin_farthest: (i32, i32),
    origin_farthest_norm: u64,
    processed_primes: usize,
    current_norm: u64,
    trapped: bool,
    evict_counter: usize,
}

impl TsuchimuraBfsV2 {
    pub fn new(step_size: f64) -> Self {
        assert!(
            step_size.is_finite() && step_size > 0.0,
            "step_size must be positive"
        );
        let step_size_sq = (step_size * step_size).round() as u64;

        Self {
            step_size,
            step_size_sq,
            spatial_grid: SpatialGrid::new(step_size),
            roots: Vec::new(),
            component_sizes: Vec::new(),
            norms: Vec::new(),
            coords: Vec::new(),
            free_slots: Vec::new(),
            origin_component: None,
            origin_farthest: (0, 0),
            origin_farthest_norm: 0,
            processed_primes: 0,
            current_norm: 0,
            trapped: false,
            evict_counter: 0,
        }
    }

    /// Initialize for upper-bound variant.
    /// All primes in the initial band are loaded and merged into a single
    /// fictitious origin component. The normal algorithm then continues
    /// forward from the highest norm in this batch.
    ///
    /// Primes must be sorted by norm (ascending).
    pub fn init_upper_bound(&mut self, band_primes: Vec<GaussianPrime>) {
        if band_primes.is_empty() {
            return;
        }

        let mut last_component_id = 0usize;

        // Process each band prime through the normal spatial grid insertion
        // and neighbor-finding logic, but without origin seeding from (1,1).
        for prime in &band_primes {
            let neighbor_components = self.find_neighbor_components(prime.a, prime.b);

            let new_component_id = if let Some(slot) = self.free_slots.pop() {
                self.roots[slot] = slot;
                self.component_sizes[slot] = 1;
                self.norms[slot] = prime.norm;
                self.coords[slot] = (prime.a, prime.b);
                slot
            } else {
                let slot = self.roots.len();
                self.roots.push(slot);
                self.component_sizes.push(1);
                self.norms.push(prime.norm);
                self.coords.push((prime.a, prime.b));
                slot
            };
            last_component_id = new_component_id;

            if !neighbor_components.is_empty() {
                let mut neighbor_roots = HashSet::new();
                for component_id in neighbor_components {
                    neighbor_roots.insert(self.find_root(component_id));
                }
                let mut merged_size = 1usize;
                for root_id in &neighbor_roots {
                    merged_size += self.component_sizes[*root_id];
                    self.roots[*root_id] = new_component_id;
                }
                self.component_sizes[new_component_id] = merged_size;
            }

            self.spatial_grid.insert(BandPrime {
                a: prime.a,
                b: prime.b,
                norm: prime.norm,
                component_id: new_component_id,
            });

            self.processed_primes += 1;
            self.current_norm = prime.norm;
        }

        // Merge all existing roots into one fictitious root rooted at
        // the highest-norm prime from the initialization batch.
        let fictitious_root = self.find_root(last_component_id);
        let mut all_roots: HashSet<usize> = HashSet::new();
        for i in 0..self.roots.len() {
            if self.component_sizes[i] > 0 || self.roots[i] == i {
                all_roots.insert(self.find_root(i));
            }
        }

        let mut total_size = 0usize;
        for &root in &all_roots {
            total_size += self.component_sizes[root];
            if root != fictitious_root {
                self.roots[root] = fictitious_root;
            }
        }
        self.component_sizes[fictitious_root] = total_size;

        self.origin_component = Some(fictitious_root);
        let last_prime = band_primes
            .last()
            .expect("non-empty band primes validated above");
        self.origin_farthest = (last_prime.a, last_prime.b);
        self.origin_farthest_norm = last_prime.norm;
    }

    pub fn step_size_sq(&self) -> u64 {
        self.step_size_sq
    }

    pub fn find_root(&mut self, component_id: usize) -> usize {
        let mut node = component_id;
        while self.roots[node] != node {
            node = self.roots[node];
        }
        let root = node;

        let mut node = component_id;
        while self.roots[node] != node {
            let parent = self.roots[node];
            self.roots[node] = root;
            node = parent;
        }

        root
    }

    pub fn process_prime<P>(&mut self, prime: P) -> bool
    where
        P: Into<GaussianPrime>,
    {
        if self.trapped {
            return true;
        }

        let prime = prime.into();
        assert!(prime.b >= 0, "expected first octant prime with b >= 0");
        assert!(
            prime.a >= prime.b,
            "expected first octant prime with a >= b"
        );
        assert!(
            prime.norm >= self.current_norm,
            "primes must be processed in nondecreasing norm order"
        );

        let neighbor_components = self.find_neighbor_components(prime.a, prime.b);

        let new_component_id = if let Some(slot) = self.free_slots.pop() {
            self.roots[slot] = slot;
            self.component_sizes[slot] = 1;
            self.norms[slot] = prime.norm;
            self.coords[slot] = (prime.a, prime.b);
            slot
        } else {
            let slot = self.roots.len();
            self.roots.push(slot);
            self.component_sizes.push(1);
            self.norms.push(prime.norm);
            self.coords.push((prime.a, prime.b));
            slot
        };

        if self.origin_component.is_none() && prime.a == 1 && prime.b == 1 {
            self.origin_component = Some(new_component_id);
            self.origin_farthest = (prime.a, prime.b);
            self.origin_farthest_norm = prime.norm;
        }

        if !neighbor_components.is_empty() {
            let mut neighbor_roots = HashSet::new();
            for component_id in neighbor_components {
                neighbor_roots.insert(self.find_root(component_id));
            }

            let mut merged_size = 1usize;
            for root_id in &neighbor_roots {
                merged_size += self.component_sizes[*root_id];
                self.roots[*root_id] = new_component_id;
            }
            self.component_sizes[new_component_id] = merged_size;

            // Track farthest point in origin component.
            if let Some(origin_id) = self.origin_component {
                let origin_root = self.find_root(origin_id);
                if origin_root == new_component_id && prime.norm > self.origin_farthest_norm {
                    self.origin_farthest = (prime.a, prime.b);
                    self.origin_farthest_norm = prime.norm;
                }
            }
        }

        self.spatial_grid.insert(BandPrime {
            a: prime.a,
            b: prime.b,
            norm: prime.norm,
            component_id: new_component_id,
        });

        self.processed_primes += 1;
        self.current_norm = prime.norm;
        self.evict_counter += 1;

        // Throttle eviction: only every 512 primes to avoid O(band_size) scan per insertion
        if self.evict_counter >= 512 {
            self.evict_counter = 0;
            self.evict_outside_band();
        }
        self.trapped = self.origin_root_left_band();
        self.trapped
    }

    pub fn find_neighbor_components(&self, a: i32, b: i32) -> Vec<usize> {
        let mut out: Vec<usize> = Vec::new();

        let (cell_a, cell_b) = self.spatial_grid.cell_coords(a, b);
        for dca in -1i32..=1 {
            for dcb in -1i32..=1 {
                let cell = (cell_a + dca, cell_b + dcb);
                let Some(indices) = self.spatial_grid.cells.get(&cell) else {
                    continue;
                };

                for &idx in indices {
                    let candidate = &self.spatial_grid.primes[idx];
                    if candidate.component_id == EVICTED_COMPONENT_ID {
                        continue;
                    }

                    let delta_a = a as i64 - candidate.a as i64;
                    let delta_b = b as i64 - candidate.b as i64;
                    let dist_sq = (delta_a * delta_a + delta_b * delta_b) as u64;
                    if dist_sq <= self.step_size_sq {
                        out.push(candidate.component_id);
                    }
                }
            }
        }

        // Dedup is cheaper than HashSet for small neighbor counts (typically < 20)
        out.sort_unstable();
        out.dedup();
        out
    }

    pub fn evict_outside_band(&mut self) {
        if self.current_norm == 0 {
            return;
        }

        let current_dist = (self.current_norm as f64).sqrt();
        let threshold = (current_dist - self.step_size).max(0.0);
        let threshold_norm = (threshold * threshold) as u64;

        // Path-compress origin chain before eviction so roots[origin_component]
        // points directly to the root (highest-norm prime, still in band).
        // This prevents eviction of intermediate chain nodes from corrupting
        // the find_root traversal from origin_component.
        let origin_root = self.origin_component.map(|oc| self.find_root(oc));

        let origin_component = self.origin_component;
        let component_free_slots = &mut self.free_slots;
        let SpatialGrid {
            cells,
            primes,
            free_slots: grid_free_slots,
            ..
        } = &mut self.spatial_grid;
        cells.retain(|_, indices| {
            indices.retain(|&idx| {
                let keep = primes[idx].norm >= threshold_norm;
                if !keep {
                    let component_id = primes[idx].component_id;
                    primes[idx].component_id = EVICTED_COMPONENT_ID;
                    grid_free_slots.push(idx);
                    // Don't free the origin_component slot or the origin root slot --
                    // origin_component is the anchor for find_root traversal, and
                    // origin_root is its direct parent after path compression.
                    if component_id != EVICTED_COMPONENT_ID
                        && Some(component_id) != origin_component
                        && Some(component_id) != origin_root
                    {
                        component_free_slots.push(component_id);
                    }
                }
                keep
            });
            !indices.is_empty()
        });
    }

    pub fn origin_root_left_band(&mut self) -> bool {
        let Some(origin_component) = self.origin_component else {
            return false;
        };
        if self.current_norm == 0 {
            return false;
        }

        let origin_root = self.find_root(origin_component);
        let root_dist = (self.norms[origin_root] as f64).sqrt();
        let current_dist = (self.current_norm as f64).sqrt();
        root_dist < (current_dist - self.step_size)
    }

    pub fn process_stream<I, P>(&mut self, primes: I) -> TsuchimuraResult
    where
        I: IntoIterator<Item = P>,
        P: Into<GaussianPrime>,
    {
        for prime in primes {
            if self.process_prime(prime) {
                break;
            }
        }
        self.current_result()
    }

    pub fn current_result(&mut self) -> TsuchimuraResult {
        let (origin_component_size, origin_root_norm) = match self.origin_component {
            Some(origin_component) => {
                let root = self.find_root(origin_component);
                (self.component_sizes[root], self.norms[root])
            }
            None => (0, 0),
        };

        let farthest_distance = (self.origin_farthest_norm as f64).sqrt();

        TsuchimuraResult {
            trapped: self.trapped,
            origin_component_size,
            processed_primes: self.processed_primes,
            origin_root_norm,
            last_norm: self.current_norm,
            farthest_point: self.origin_farthest,
            farthest_distance,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::{GaussianPrime, TsuchimuraBfsV2, EVICTED_COMPONENT_ID};

    fn sqrt2() -> f64 {
        2.0_f64.sqrt()
    }

    #[test]
    fn test_single_prime() {
        let mut bfs = TsuchimuraBfsV2::new(sqrt2());
        let trapped = bfs.process_prime((1, 1));

        assert!(!trapped);
        assert_eq!(bfs.find_root(0), 0);

        let result = bfs.current_result();
        assert_eq!(result.origin_component_size, 1);
        assert_eq!(result.origin_root_norm, 2);
    }

    #[test]
    fn test_two_connected() {
        let mut bfs = TsuchimuraBfsV2::new(sqrt2());
        bfs.process_prime((1, 1));
        bfs.process_prime((2, 1));

        assert_eq!(bfs.find_root(0), 1);
        let result = bfs.current_result();
        assert_eq!(result.origin_component_size, 2);
        assert_eq!(result.origin_root_norm, 5);
    }

    #[test]
    fn test_two_disconnected() {
        let mut bfs = TsuchimuraBfsV2::new(sqrt2());
        bfs.process_prime((1, 1));
        bfs.process_prime((5, 2));

        assert_eq!(bfs.find_root(0), 0);
        let result = bfs.current_result();
        assert_eq!(result.origin_component_size, 1);
    }

    #[test]
    fn test_arborescence_root() {
        let mut bfs = TsuchimuraBfsV2::new(sqrt2());
        let chain = [(1, 1), (2, 1), (3, 2), (4, 1), (5, 2)];

        for (idx, p) in chain.into_iter().enumerate() {
            bfs.process_prime(p);
            assert_eq!(bfs.find_root(0), idx);
        }

        let result = bfs.current_result();
        assert_eq!(result.origin_component_size, chain.len());
        assert_eq!(result.origin_root_norm, 29);
    }

    #[test]
    fn test_band_eviction() {
        let mut bfs = TsuchimuraBfsV2::new(sqrt2());
        bfs.process_prime((1, 1));
        bfs.process_prime((10, 1));
        // Force eviction (normally throttled to every 512 primes)
        bfs.evict_outside_band();

        let still_has_origin = bfs
            .spatial_grid
            .cells
            .values()
            .flat_map(|cell| cell.iter().copied())
            .any(|idx| {
                let p = &bfs.spatial_grid.primes[idx];
                p.a == 1 && p.b == 1 && p.component_id != EVICTED_COMPONENT_ID
            });

        assert!(!still_has_origin, "old prime should be evicted from band");
        assert_eq!(
            bfs.spatial_grid.primes[0].component_id, EVICTED_COMPONENT_ID,
            "evicted prime should be tombstoned in flat storage"
        );
    }

    fn is_prime(n: u64) -> bool {
        if n < 2 {
            return false;
        }
        if n.is_multiple_of(2) {
            return n == 2;
        }

        let mut d = 3u64;
        while d * d <= n {
            if n.is_multiple_of(d) {
                return false;
            }
            d += 2;
        }
        true
    }

    fn gaussian_primes_first_octant(norm_bound: u64) -> Vec<GaussianPrime> {
        let max_a = (norm_bound as f64).sqrt() as i32;
        let mut out = Vec::new();

        for a in 1..=max_a {
            let a_u = a as u64;

            if a_u * a_u <= norm_bound && is_prime(a_u) && a_u % 4 == 3 {
                out.push(GaussianPrime::new(a, 0, a_u * a_u));
            }

            for b in 1..=a {
                let n = (a as i64 * a as i64 + b as i64 * b as i64) as u64;
                if n <= norm_bound && is_prime(n) {
                    out.push(GaussianPrime::new(a, b, n));
                }
            }
        }

        out.sort_by(|x, y| {
            x.norm
                .cmp(&y.norm)
                .then_with(|| x.a.cmp(&y.a))
                .then_with(|| x.b.cmp(&y.b))
        });
        out
    }

    #[test]
    fn test_k_sqrt2_manual() {
        let stream = gaussian_primes_first_octant(1_000);
        let mut bfs = TsuchimuraBfsV2::new(sqrt2());
        let result = bfs.process_stream(stream);

        assert!(result.trapped, "k=sqrt(2) should trap in first octant");
        assert_eq!(result.origin_component_size, 14);
        assert_eq!(result.farthest_point, (11, 4));
    }

    #[test]
    fn test_reference_regression_points() {
        use super::super::prime_stream::generate_sorted_primes;

        let stream = generate_sorted_primes(2_000_000);
        let cases = [
            ("sqrt(2)", 2.0_f64.sqrt(), 14usize, (11, 4)),
            ("sqrt(4)", 4.0_f64.sqrt(), 92usize, (42, 17)),
            ("sqrt(8)", 8.0_f64.sqrt(), 380usize, (84, 41)),
            ("sqrt(10)", 10.0_f64.sqrt(), 31_221usize, (976, 311)),
        ];

        for (label, k, expected_size, expected_farthest) in cases {
            let mut bfs = TsuchimuraBfsV2::new(k);
            let result = bfs.process_stream(stream.iter().copied());

            assert!(result.trapped, "{} should trap in first octant", label);
            assert_eq!(
                result.origin_component_size, expected_size,
                "component size mismatch for {}",
                label
            );
            assert_eq!(
                result.farthest_point, expected_farthest,
                "farthest point mismatch for {}",
                label
            );
        }
    }
}
