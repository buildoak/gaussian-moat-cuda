use super::segmented_sieve::StripSieve;
use super::union_find::UnionFind;
use std::collections::HashMap;
use std::time::{Duration, Instant};

pub struct SegmentedBfs {
    norm_bound: u64,
    strip_height: u64,
    step_size: f64,
}

pub struct SegmentedBfsResult {
    pub trapped: bool,
    pub origin_component_size: usize,
    pub max_norm_reached: u64,
    pub strips_processed: u64,
    pub total_primes: usize,
    pub time_elapsed: Duration,
}

/// Precompute all integer offsets (dx, dy) with dx^2 + dy^2 <= k^2, excluding (0,0).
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

/// Generate unique D4 images of point (a, b).
fn d4_images(a: i64, b: i64) -> Vec<(i64, i64)> {
    let candidates = [
        (a, b),
        (-a, b),
        (a, -b),
        (-a, -b),
        (b, a),
        (-b, a),
        (b, -a),
        (-b, -a),
    ];
    let mut images = Vec::with_capacity(8);
    for &(x, y) in &candidates {
        if !images.contains(&(x, y)) {
            images.push((x, y));
        }
    }
    images
}

/// Canonicalize (x, y) to first octant: (a, b) with a >= b >= 0.
fn canonicalize(x: i64, y: i64) -> (u64, u64) {
    let (mut a, mut b) = (x.unsigned_abs(), y.unsigned_abs());
    if a < b {
        std::mem::swap(&mut a, &mut b);
    }
    (a, b)
}

impl SegmentedBfs {
    pub fn new(norm_bound: u64, strip_height: u64, step_size: f64) -> Self {
        Self {
            norm_bound,
            strip_height,
            step_size,
        }
    }

    pub fn run(&self) -> SegmentedBfsResult {
        let start = Instant::now();
        let strip_sieve = StripSieve::new(self.norm_bound, self.strip_height);
        let k = self.step_size;
        let k_ceil = k.ceil() as u64;
        let k_sq = k * k;
        let radius = strip_sieve.radius();
        let norm_bound = self.norm_bound;
        let offsets = precompute_offsets(k);

        let mut uf = UnionFind::new(0);
        let mut origin_id: Option<usize> = None;
        let mut total_primes = 0usize;
        let mut strips_processed = 0u64;

        // Prior-strip points that can still connect to upcoming strips.
        let mut active_boundary: Vec<(u64, u64, usize)> = Vec::new();

        let max_b = strip_sieve.max_b();
        let strip_height = self.strip_height;
        let mut b_pos = 0u64;

        while b_pos <= max_b {
            let strip = strip_sieve.generate_strip(b_pos);
            let b_end = strip.b_end;
            strips_processed += 1;

            // Collect primes in this strip.
            let primes: Vec<(u64, u64)> = strip.iter_primes().collect();
            let n = primes.len();
            total_primes += n;

            // Any boundary point with b + k_ceil < this strip start can never connect now.
            active_boundary.retain(|&(_, b, _)| b + k_ceil >= strip.b_start);

            if n == 0 {
                b_pos += strip_height;
                continue;
            }

            // Assign global UF IDs with norms.
            let mut ids: Vec<usize> = Vec::with_capacity(n);
            for &(a, b) in &primes {
                let norm_u128 = (a as u128 * a as u128) + (b as u128 * b as u128);
                debug_assert!(
                    norm_u128 <= norm_bound as u128,
                    "strip prime norm {} exceeds bound {}",
                    norm_u128,
                    norm_bound
                );
                ids.push(uf.add_with_norm(norm_u128 as u64));
            }

            // Position -> index lookup.
            let mut pos_map: HashMap<(u64, u64), usize> = HashMap::with_capacity(n);
            for (i, &(a, b)) in primes.iter().enumerate() {
                pos_map.insert((a, b), i);
            }

            // Within-strip connectivity via D4 neighbor expansion.
            for i in 0..n {
                let (a, b) = primes[i];
                let images = d4_images(a as i64, b as i64);
                for (ix, iy) in images {
                    for &(dx, dy) in &offsets {
                        let nx = ix + dx as i64;
                        let ny = iy + dy as i64;
                        let (ca, cb) = canonicalize(nx, ny);
                        if ca == 0 || ca > radius {
                            continue;
                        }
                        let pnorm = ca as u128 * ca as u128 + cb as u128 * cb as u128;
                        if pnorm > norm_bound as u128 {
                            continue;
                        }
                        // Must be in current strip.
                        if cb >= strip.b_start && cb < b_end {
                            if let Some(&j) = pos_map.get(&(ca, cb)) {
                                if i != j {
                                    uf.union(ids[i], ids[j]);
                                }
                            }
                        }
                    }
                }
            }

            // Cross-strip connectivity.
            if !active_boundary.is_empty() {
                // Current strip bottom zone: primes with b < b_start + k_ceil.
                let bottom_zone: Vec<(usize, u64, u64)> = primes
                    .iter()
                    .enumerate()
                    .filter(|(_, &(_, b))| b < b_pos + k_ceil)
                    .map(|(i, &(a, b))| (i, a, b))
                    .collect();

                for &(pa, pb, pid) in &active_boundary {
                    let p_images = d4_images(pa as i64, pb as i64);
                    for &(ci, ca, cb) in &bottom_zone {
                        let c_images = d4_images(ca as i64, cb as i64);
                        let connected = p_images.iter().any(|&(px, py)| {
                            c_images.iter().any(|&(cx, cy)| {
                                let ddx = (px - cx) as f64;
                                let ddy = (py - cy) as f64;
                                ddx * ddx + ddy * ddy <= k_sq
                            })
                        });
                        if connected {
                            uf.union(pid, ids[ci]);
                        }
                    }
                }
            }

            // Track origin prime (1,1).
            if origin_id.is_none() {
                if let Some(&idx) = pos_map.get(&(1, 1)) {
                    origin_id = Some(ids[idx]);
                }
            }

            // Save this strip's top boundary for subsequent strips.
            active_boundary.extend(
                primes
                    .iter()
                    .enumerate()
                    .filter(|(_, &(_, b))| b + k_ceil >= b_end)
                    .map(|(i, &(a, b))| (a, b, ids[i])),
            );

            b_pos += strip_height;

            if strips_processed % 100 == 0 {
                eprintln!(
                    "  strip {}: b={}, primes={}, elapsed={:?}",
                    strips_processed,
                    b_pos,
                    total_primes,
                    start.elapsed()
                );
            }
        }

        let time_elapsed = start.elapsed();

        match origin_id {
            Some(oid) => {
                let size = uf.component_size(oid);
                let max_norm = uf.component_max_norm(oid);
                let trapped = (max_norm as f64) < (norm_bound as f64) * 0.9;

                SegmentedBfsResult {
                    trapped,
                    origin_component_size: size,
                    max_norm_reached: max_norm,
                    strips_processed,
                    total_primes,
                    time_elapsed,
                }
            }
            None => SegmentedBfsResult {
                trapped: true,
                origin_component_size: 0,
                max_norm_reached: 0,
                strips_processed,
                total_primes,
                time_elapsed,
            },
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::compute::bfs_cpu::CpuBfs;
    use crate::compute::gaussian_gen::generate_gaussian_primes;
    use crate::compute::rational_sieve::SegmentedSieve;

    fn build_bitmap(norm_bound: u64) -> crate::compute::bitmap::OctantBitmap {
        let sieve = SegmentedSieve::new();
        let primes = sieve.sieve(norm_bound);
        generate_gaussian_primes(&primes, norm_bound)
    }

    #[test]
    fn test_segmented_matches_whole_k2() {
        let norm_bound = 10_000u64;
        let k = 2.0;
        let bitmap = build_bitmap(norm_bound);
        let whole = CpuBfs::flood_fill_octant(&bitmap, k, norm_bound);
        let seg = SegmentedBfs::new(norm_bound, 50, k);
        let seg_result = seg.run();
        assert_eq!(
            seg_result.origin_component_size, whole.reachable_count,
            "Segmented k=2 size {} != whole {}",
            seg_result.origin_component_size, whole.reachable_count
        );
        assert_eq!(seg_result.trapped, whole.trapped);
        assert_eq!(seg_result.max_norm_reached, whole.max_norm_reached);
    }

    #[test]
    fn test_segmented_matches_whole_k3() {
        let norm_bound = 100_000u64;
        let k = 3.0;
        let bitmap = build_bitmap(norm_bound);
        let whole = CpuBfs::flood_fill_octant(&bitmap, k, norm_bound);
        let seg = SegmentedBfs::new(norm_bound, 100, k);
        let seg_result = seg.run();
        assert_eq!(
            seg_result.origin_component_size, whole.reachable_count,
            "Segmented k=3 size {} != whole {}",
            seg_result.origin_component_size, whole.reachable_count
        );
        assert_eq!(seg_result.trapped, whole.trapped);
    }

    #[test]
    fn test_strip_height_invariance() {
        let norm_bound = 10_000u64;
        let k = 2.0;
        let r1 = SegmentedBfs::new(norm_bound, 10, k).run();
        let r2 = SegmentedBfs::new(norm_bound, 50, k).run();
        let r3 = SegmentedBfs::new(norm_bound, 200, k).run();
        assert_eq!(r1.origin_component_size, r2.origin_component_size);
        assert_eq!(r2.origin_component_size, r3.origin_component_size);
        assert_eq!(r1.max_norm_reached, r2.max_norm_reached);
    }

    #[test]
    fn test_segmented_k2_known_count() {
        let seg = SegmentedBfs::new(10_000, 50, 2.0);
        let result = seg.run();
        assert_eq!(
            result.origin_component_size, 92,
            "k=2 segmented should find 92 octant primes reachable, got {}",
            result.origin_component_size
        );
        assert!(result.trapped);
    }

    #[test]
    fn test_segmented_k3_known_count() {
        let seg = SegmentedBfs::new(100_000, 100, 3.0);
        let result = seg.run();
        assert_eq!(
            result.origin_component_size, 380,
            "k=3 segmented should find 380 octant primes reachable, got {}",
            result.origin_component_size
        );
        assert!(result.trapped);
    }
}
