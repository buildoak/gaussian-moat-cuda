use std::collections::{HashMap, HashSet};

use super::prime_stream::GaussianPrime;

#[derive(Clone, Debug)]
struct BandPrime {
    a: i32,
    b: i32,
    norm: u64,
    component_id: usize,
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct TsuchimuraResult {
    pub trapped: bool,
    pub origin_component_size: usize,
    pub processed_primes: usize,
    pub origin_root_norm: u64,
    pub last_norm: u64,
    pub farthest_point: (i32, i32),
    pub farthest_distance: f64,
}

/// Tsuchimura's banded arborescence algorithm in the first octant.
pub struct TsuchimuraBfs {
    step_size: f64,
    step_size_sq: u64,
    step_floor: i32,
    band_primes: HashMap<i32, Vec<BandPrime>>, // keyed by b

    // Union-find style parent pointers, with the constraint that each merge
    // points old roots to the newly added prime.
    roots: Vec<usize>,
    component_sizes: Vec<usize>,

    // Per-prime metadata by component id.
    norms: Vec<u64>,
    coords: Vec<(i32, i32)>,

    origin_component: Option<usize>,
    origin_farthest: (i32, i32),
    origin_farthest_norm: u64,
    processed_primes: usize,
    current_norm: u64,
    trapped: bool,
}

impl TsuchimuraBfs {
    pub fn new(step_size: f64) -> Self {
        assert!(
            step_size.is_finite() && step_size > 0.0,
            "step_size must be positive"
        );
        let step_size_sq = (step_size * step_size).round() as u64;

        Self {
            step_size,
            step_size_sq,
            step_floor: step_size.floor() as i32,
            band_primes: HashMap::new(),
            roots: Vec::new(),
            component_sizes: Vec::new(),
            norms: Vec::new(),
            coords: Vec::new(),
            origin_component: None,
            origin_farthest: (0, 0),
            origin_farthest_norm: 0,
            processed_primes: 0,
            current_norm: 0,
            trapped: false,
        }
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

        let new_component_id = self.roots.len();
        self.roots.push(new_component_id);
        self.component_sizes.push(1);
        self.norms.push(prime.norm);
        self.coords.push((prime.a, prime.b));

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

            // Track farthest point in origin component
            if let Some(origin_id) = self.origin_component {
                let origin_root = self.find_root(origin_id);
                if origin_root == new_component_id && prime.norm > self.origin_farthest_norm {
                    self.origin_farthest = (prime.a, prime.b);
                    self.origin_farthest_norm = prime.norm;
                }
            }
        }

        self.band_primes
            .entry(prime.b)
            .or_default()
            .push(BandPrime {
                a: prime.a,
                b: prime.b,
                norm: prime.norm,
                component_id: new_component_id,
            });

        self.processed_primes += 1;
        self.current_norm = prime.norm;

        self.evict_outside_band();
        self.trapped = self.origin_root_left_band();
        self.trapped
    }

    pub fn find_neighbor_components(&self, a: i32, b: i32) -> Vec<usize> {
        let mut out = Vec::new();
        let mut seen = HashSet::new();

        let b_lo = b - self.step_floor;
        let b_hi = b + self.step_floor;

        for b2 in b_lo..=b_hi {
            let Some(candidates) = self.band_primes.get(&b2) else {
                continue;
            };

            for candidate in candidates {
                let da = a as i64 - candidate.a as i64;
                let db = b as i64 - candidate.b as i64;
                let dist_sq = (da * da + db * db) as u64;
                if dist_sq <= self.step_size_sq && seen.insert(candidate.component_id) {
                    out.push(candidate.component_id);
                }
            }
        }

        out
    }

    pub fn evict_outside_band(&mut self) {
        if self.current_norm == 0 {
            return;
        }

        let current_dist = (self.current_norm as f64).sqrt();
        let threshold = (current_dist - self.step_size).max(0.0);
        let threshold_norm = (threshold * threshold) as u64;

        self.band_primes.retain(|_, primes| {
            primes.retain(|prime| prime.norm >= threshold_norm);
            !primes.is_empty()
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
    use super::{GaussianPrime, TsuchimuraBfs};

    fn sqrt2() -> f64 {
        2.0_f64.sqrt()
    }

    #[test]
    fn test_single_prime() {
        let mut bfs = TsuchimuraBfs::new(sqrt2());
        let trapped = bfs.process_prime((1, 1));

        assert!(!trapped);
        assert_eq!(bfs.find_root(0), 0);

        let result = bfs.current_result();
        assert_eq!(result.origin_component_size, 1);
        assert_eq!(result.origin_root_norm, 2);
    }

    #[test]
    fn test_two_connected() {
        let mut bfs = TsuchimuraBfs::new(sqrt2());
        bfs.process_prime((1, 1));
        bfs.process_prime((2, 1));

        assert_eq!(bfs.find_root(0), 1);
        let result = bfs.current_result();
        assert_eq!(result.origin_component_size, 2);
        assert_eq!(result.origin_root_norm, 5);
    }

    #[test]
    fn test_two_disconnected() {
        let mut bfs = TsuchimuraBfs::new(sqrt2());
        bfs.process_prime((1, 1));
        bfs.process_prime((5, 2));

        assert_eq!(bfs.find_root(0), 0);
        let result = bfs.current_result();
        assert_eq!(result.origin_component_size, 1);
    }

    #[test]
    fn test_arborescence_root() {
        let mut bfs = TsuchimuraBfs::new(sqrt2());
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
        let mut bfs = TsuchimuraBfs::new(sqrt2());
        bfs.process_prime((1, 1));
        bfs.process_prime((10, 1));

        let still_has_origin = bfs
            .band_primes
            .get(&1)
            .map(|row| row.iter().any(|p| p.a == 1 && p.b == 1))
            .unwrap_or(false);
        assert!(!still_has_origin, "old prime should be evicted from band");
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
        let mut bfs = TsuchimuraBfs::new(sqrt2());
        let result = bfs.process_stream(stream);

        assert!(result.trapped, "k=sqrt(2) should trap in first octant");
        assert_eq!(result.origin_component_size, 14);
    }
}
