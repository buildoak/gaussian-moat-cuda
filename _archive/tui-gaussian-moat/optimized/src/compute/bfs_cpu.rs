use super::bitmap::OctantBitmap;
use std::collections::VecDeque;

/// Result of a BFS flood fill from origin.
pub struct BfsResult {
    pub trapped: bool,
    pub reachable_count: usize,
    pub max_norm_reached: u64,
    pub levels: usize,
    pub frontier_history: Vec<usize>,
}

pub struct CpuBfs;

impl CpuBfs {
    /// Precompute all integer offset pairs (dx, dy) such that dx^2 + dy^2 <= k^2.
    fn precompute_offsets(k: f64) -> Vec<(i32, i32)> {
        let k_sq = (k * k) as i64;
        let k_int = k.ceil() as i32;
        let mut offsets = Vec::new();
        for dx in -k_int..=k_int {
            for dy in -k_int..=k_int {
                let dist_sq = (dx as i64) * (dx as i64) + (dy as i64) * (dy as i64);
                if dist_sq <= k_sq && (dx != 0 || dy != 0) {
                    offsets.push((dx, dy));
                }
            }
        }
        offsets
    }

    /// BFS flood fill from origin Gaussian prime (1,1) = 1+i.
    /// Step size k: two primes are connected if their Euclidean distance <= k.
    /// norm_bound: only consider primes with norm <= norm_bound.
    pub fn flood_fill(bitmap: &OctantBitmap, step_size: f64, norm_bound: u64) -> BfsResult {
        let offsets = Self::precompute_offsets(step_size);
        let radius = bitmap.radius() as i64;

        // Visited set: dense bitmap over [-radius, radius]^2
        let side = (2 * radius + 1) as usize;
        let mut visited = vec![false; side * side];

        let idx =
            |x: i64, y: i64| -> usize { ((x + radius) as usize) * side + ((y + radius) as usize) };

        let in_bounds =
            |x: i64, y: i64| -> bool { x >= -radius && x <= radius && y >= -radius && y <= radius };

        // Start from (1, 1) which represents 1+i (norm 2)
        let start = (1i64, 1i64);
        if !bitmap.is_prime(start.0, start.1) {
            return BfsResult {
                trapped: true,
                reachable_count: 0,
                max_norm_reached: 0,
                levels: 0,
                frontier_history: vec![],
            };
        }

        let mut queue = VecDeque::new();
        queue.push_back(start);
        visited[idx(start.0, start.1)] = true;

        let mut max_norm: u64 = (start.0 * start.0 + start.1 * start.1) as u64;
        let mut reachable_count = 1usize;
        let mut levels = 0usize;
        let mut frontier_history = Vec::new();

        // BFS level by level
        while !queue.is_empty() {
            let level_size = queue.len();
            frontier_history.push(level_size);
            levels += 1;

            for _ in 0..level_size {
                let (x, y) = queue.pop_front().expect("queue size checked above");

                for &(dx, dy) in &offsets {
                    let nx = x + dx as i64;
                    let ny = y + dy as i64;

                    if !in_bounds(nx, ny) {
                        continue;
                    }

                    let norm = (nx * nx + ny * ny) as u64;
                    if norm > norm_bound || norm == 0 {
                        continue;
                    }

                    let vi = idx(nx, ny);
                    if visited[vi] {
                        continue;
                    }

                    if !bitmap.is_prime(nx, ny) {
                        continue;
                    }

                    visited[vi] = true;
                    reachable_count += 1;
                    if norm > max_norm {
                        max_norm = norm;
                    }
                    queue.push_back((nx, ny));
                }
            }
        }

        // Determine if trapped: if max norm reached is < 90% of norm_bound, consider trapped.
        let trapped = (max_norm as f64) < (norm_bound as f64) * 0.9;

        BfsResult {
            trapped,
            reachable_count,
            max_norm_reached: max_norm,
            levels,
            frontier_history,
        }
    }

    #[inline]
    fn for_each_unique_d4_image(mut a: i64, mut b: i64, mut f: impl FnMut(i64, i64)) {
        if a < b {
            std::mem::swap(&mut a, &mut b);
        }
        let images = [
            (a, b),
            (-a, b),
            (a, -b),
            (-a, -b),
            (b, a),
            (-b, a),
            (b, -a),
            (-b, -a),
        ];

        for i in 0..images.len() {
            let (x, y) = images[i];
            let mut duplicate = false;
            for &(px, py) in &images[..i] {
                if px == x && py == y {
                    duplicate = true;
                    break;
                }
            }
            if !duplicate {
                f(x, y);
            }
        }
    }

    /// Octant-space BFS flood fill.
    /// Queue stores canonical octant coordinates (a, b) with a >= b >= 0, a > 0.
    /// For each state, we expand neighbors from all its unique D4 images, then
    /// canonicalize neighbors back to octant coordinates.
    pub fn flood_fill_octant(bitmap: &OctantBitmap, step_size: f64, norm_bound: u64) -> BfsResult {
        let offsets = Self::precompute_offsets(step_size);
        let radius = bitmap.radius();
        let mut work = bitmap.clone();

        if !work.is_prime(1, 1) {
            return BfsResult {
                trapped: true,
                reachable_count: 0,
                max_norm_reached: 0,
                levels: 0,
                frontier_history: vec![],
            };
        }

        work.clear(1, 1);

        let mut queue: VecDeque<(u64, u64)> = VecDeque::new();
        queue.push_back((1, 1));

        let mut max_norm: u64 = 2;
        let mut reachable_count = 1usize;
        let mut levels = 0usize;
        let mut frontier_history = Vec::new();

        while !queue.is_empty() {
            let level_size = queue.len();
            frontier_history.push(level_size);
            levels += 1;

            for _ in 0..level_size {
                let (a, b) = queue.pop_front().expect("queue size checked above");

                Self::for_each_unique_d4_image(a as i64, b as i64, |ix, iy| {
                    for &(dx, dy) in &offsets {
                        let nx = ix + dx as i64;
                        let ny = iy + dy as i64;

                        let nx_abs = nx.unsigned_abs();
                        let ny_abs = ny.unsigned_abs();
                        let norm =
                            (nx_abs as u128 * nx_abs as u128) + (ny_abs as u128 * ny_abs as u128);

                        if norm == 0 || norm > norm_bound as u128 {
                            continue;
                        }

                        let (mut ca, mut cb) = (nx_abs, ny_abs);
                        if ca < cb {
                            std::mem::swap(&mut ca, &mut cb);
                        }
                        if ca == 0 || ca > radius {
                            continue;
                        }

                        if !work.is_prime(ca as i64, cb as i64) {
                            continue;
                        }

                        work.clear(ca, cb);
                        reachable_count += 1;

                        let canonical_norm = (ca as u128 * ca as u128) + (cb as u128 * cb as u128);
                        if canonical_norm > max_norm as u128 {
                            max_norm = canonical_norm as u64;
                        }

                        queue.push_back((ca, cb));
                    }
                });
            }
        }

        let trapped = (max_norm as f64) < (norm_bound as f64) * 0.9;

        BfsResult {
            trapped,
            reachable_count,
            max_norm_reached: max_norm,
            levels,
            frontier_history,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::compute::gaussian_gen::generate_gaussian_primes;
    use crate::compute::rational_sieve::SegmentedSieve;

    fn build_bitmap(norm_bound: u64) -> OctantBitmap {
        let sieve = SegmentedSieve::new();
        let primes = sieve.sieve(norm_bound);
        generate_gaussian_primes(&primes, norm_bound)
    }

    #[test]
    fn test_precompute_offsets_k2() {
        let offsets = CpuBfs::precompute_offsets(2.0);
        // dx^2 + dy^2 <= 4, excluding (0,0)
        // (-2,0),(-1,-1),(-1,0),(-1,1),(0,-2),(0,-1),(0,1),(0,2),(1,-1),(1,0),(1,1),(2,0)
        assert_eq!(offsets.len(), 12);
    }

    #[test]
    fn test_precompute_offsets_k3() {
        let offsets = CpuBfs::precompute_offsets(3.0);
        // dx^2 + dy^2 <= 9, excluding (0,0) => 28 offsets
        assert_eq!(offsets.len(), 28);
    }

    #[test]
    fn test_bfs_starts_from_1_1() {
        let bitmap = build_bitmap(100);
        let result = CpuBfs::flood_fill(&bitmap, 0.5, 100);
        // Step 0.5: no other Gaussian prime is reachable from (1,1).
        assert_eq!(result.reachable_count, 1);
    }

    #[test]
    fn test_bfs_k2_norm_10000() {
        let bitmap = build_bitmap(10_000);
        let result = CpuBfs::flood_fill(&bitmap, 2.0, 10_000);
        assert!(result.trapped, "k=2.0 should be trapped at norm 10000");
        assert_eq!(result.reachable_count, 720, "k=2.0 reachable should be 720");
    }

    #[test]
    fn test_bfs_k3_norm_100000() {
        let bitmap = build_bitmap(100_000);
        let result = CpuBfs::flood_fill(&bitmap, 3.0, 100_000);
        assert!(result.trapped, "k=3.0 should be trapped at norm 100000");
        assert_eq!(
            result.reachable_count, 2996,
            "k=3.0 reachable should be 2996"
        );
    }

    #[test]
    fn test_bfs_octant_k2_norm_10000() {
        let bitmap = build_bitmap(10_000);
        let dense = CpuBfs::flood_fill(&bitmap, 2.0, 10_000);
        let octant = CpuBfs::flood_fill_octant(&bitmap, 2.0, 10_000);

        assert_eq!(dense.trapped, octant.trapped);
        assert_eq!(dense.max_norm_reached, octant.max_norm_reached);
        assert_eq!(octant.reachable_count, 92, "octant reachable should be 92");
    }

    #[test]
    fn test_bfs_octant_k3_norm_100000() {
        let bitmap = build_bitmap(100_000);
        let dense = CpuBfs::flood_fill(&bitmap, 3.0, 100_000);
        let octant = CpuBfs::flood_fill_octant(&bitmap, 3.0, 100_000);

        assert_eq!(dense.trapped, octant.trapped);
        assert_eq!(dense.max_norm_reached, octant.max_norm_reached);
        assert_eq!(
            octant.reachable_count, 380,
            "octant reachable should be 380"
        );
    }
}
