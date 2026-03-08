use super::concurrent_uf::ConcurrentUnionFind;
use super::donut_block_sieve::DonutBlockSieve;
use rayon::prelude::*;
use std::collections::HashMap;
use std::sync::atomic::{AtomicBool, AtomicUsize, Ordering};
use std::time::{Duration, Instant};

pub struct UltimateBfs {
    norm_bound: u64,
    strip_height: u64,
    step_size: f64,
    patience: u32,
}

pub struct UltimateBfsResult {
    pub trapped: bool,
    pub early_terminated: bool,
    pub origin_component_size: usize,
    pub max_norm_reached: u64,
    pub strips_processed: u64,
    pub total_strips: u64,
    pub total_primes: usize,
    pub time_elapsed: Duration,
    /// Per-strip diagnostics: (strip_index, primes_in_strip, skipped, checked)
    pub strip_skip_stats: Vec<(u64, usize, usize, usize)>,
    pub total_pass2_skipped: usize,
    pub total_pass2_checked: usize,
}

impl UltimateBfsResult {
    /// Overall skip rate across all strips.
    pub fn skip_rate(&self) -> f64 {
        let total = self.total_pass2_skipped + self.total_pass2_checked;
        if total == 0 {
            0.0
        } else {
            self.total_pass2_skipped as f64 / total as f64 * 100.0
        }
    }
}

/// Precompute all integer offsets (dx, dy) with dx^2 + dy^2 <= k^2, excluding (0,0).
///
/// Returns two lists:
/// - `same_parity`: offsets where |dx| % 2 == |dy| % 2, for connecting primes
///   with norm > 2 to each other (both have a+b odd).
/// - `cross_parity`: offsets where |dx| % 2 != |dy| % 2, for connecting the
///   origin prime (1,1) with norm=2 (a+b even) to primes with a+b odd.
///
/// For the vast majority of primes (norm > 2), only same_parity offsets are
/// needed, cutting offset count roughly in half.
fn precompute_offsets(k: f64) -> (Vec<(i32, i32)>, Vec<(i32, i32)>) {
    let k_sq = (k * k) as i64;
    let k_int = k.ceil() as i32;
    let mut same_parity = Vec::new();
    let mut cross_parity = Vec::new();
    for dx in -k_int..=k_int {
        for dy in -k_int..=k_int {
            if dx == 0 && dy == 0 {
                continue;
            }
            let dist_sq = (dx as i64) * (dx as i64) + (dy as i64) * (dy as i64);
            if dist_sq > k_sq {
                continue;
            }
            if dx.abs() % 2 == dy.abs() % 2 {
                same_parity.push((dx, dy));
            } else {
                cross_parity.push((dx, dy));
            }
        }
    }
    (same_parity, cross_parity)
}

/// Generate unique D4 images of point (a, b) on the stack.
///
/// Returns a fixed-size array and the count of distinct images.
/// For interior points (b > 0, b < a): 8 distinct images.
/// For axis points (b = 0) or diagonal points (b = a): 4 distinct images.
#[inline(always)]
fn d4_images(a: i64, b: i64) -> ([(i64, i64); 8], usize) {
    if b == 0 {
        // Axis: (a,0), (-a,0), (0,a), (0,-a)
        let arr = [
            (a, 0),
            (-a, 0),
            (0, a),
            (0, -a),
            (0, 0),
            (0, 0),
            (0, 0),
            (0, 0), // padding, unused
        ];
        (arr, 4)
    } else if a == b {
        // Diagonal: (a,a), (-a,a), (a,-a), (-a,-a)
        let arr = [
            (a, a),
            (-a, a),
            (a, -a),
            (-a, -a),
            (0, 0),
            (0, 0),
            (0, 0),
            (0, 0), // padding, unused
        ];
        (arr, 4)
    } else {
        // Interior: all 8 are distinct
        let arr = [
            (a, b),
            (-a, b),
            (a, -b),
            (-a, -b),
            (b, a),
            (-b, a),
            (b, -a),
            (-b, -a),
        ];
        (arr, 8)
    }
}

/// Canonicalize (x, y) to first octant: (a, b) with a >= b >= 0.
fn canonicalize(x: i64, y: i64) -> (u64, u64) {
    let (mut a, mut b) = (x.unsigned_abs(), y.unsigned_abs());
    if a < b {
        std::mem::swap(&mut a, &mut b);
    }
    (a, b)
}

impl UltimateBfs {
    pub fn new(norm_bound: u64, strip_height: u64, step_size: f64, patience: u32) -> Self {
        Self {
            norm_bound,
            strip_height,
            step_size,
            patience,
        }
    }

    pub fn run(&self) -> UltimateBfsResult {
        const SAMPLE_COUNT: usize = 3;

        let start = Instant::now();
        let strip_sieve = DonutBlockSieve::new(self.norm_bound, self.strip_height);
        let k = self.step_size;
        let k_ceil = k.ceil() as u64;
        let radius = strip_sieve.radius();
        let norm_bound = self.norm_bound;
        let (offsets_same, offsets_cross) = precompute_offsets(k);
        let sample_offsets: &[(i32, i32)] = &offsets_same[..SAMPLE_COUNT.min(offsets_same.len())];

        let n_for_est = norm_bound.max(3) as f64;
        let estimated_capacity = ((n_for_est / (2.0 * n_for_est.ln())) * 1.5).ceil() as usize;
        let uf = ConcurrentUnionFind::new(estimated_capacity.max(16));

        let mut origin_id: Option<usize> = None;
        let mut total_primes = 0usize;
        let mut strips_processed = 0u64;
        let mut early_terminated = false;
        let mut total_pass2_skipped = 0usize;
        let mut total_pass2_checked = 0usize;
        let mut strip_skip_stats: Vec<(u64, usize, usize, usize)> = Vec::new();

        // Global dominant component tracking.
        let mut global_dominant_id: Option<usize> = None;
        let mut global_dominant_size: usize = 0;

        // Early termination patience tracking.
        let mut prev_origin_size: Option<usize> = None;
        let mut prev_origin_max_norm: Option<u64> = None;
        let mut strips_without_growth = 0u32;

        // Prior-strip points that can still connect to upcoming strips.
        let mut active_boundary: Vec<(u64, u64, usize)> = Vec::new();

        let max_b = strip_sieve.max_b();
        let strip_height = self.strip_height;
        let total_strips = (max_b / strip_height) + 1;
        let sh = strip_height as usize;
        let grid_width = (radius + 1) as usize;
        let mut b_pos = 0u64;

        const EMPTY: u32 = u32::MAX;
        let mut grid: Vec<u32> = vec![EMPTY; grid_width * sh];

        // Bitvec for marking primes identified as dominant during sampling.
        // Allocated once and reused per strip.
        let mut is_dominant: Vec<AtomicBool> = Vec::new();

        while b_pos <= max_b {
            let strip = strip_sieve.generate_strip(b_pos);
            let b_end = strip.b_end;
            let b_start = strip.b_start;
            strips_processed += 1;

            let primes: Vec<(u64, u64)> = strip.iter_primes().collect();
            let n = primes.len();
            total_primes += n;

            // Prune stale boundary points.
            active_boundary.retain(|&(_, b, _)| b + k_ceil >= b_start);

            if n == 0 {
                if let Some(oid) = origin_id {
                    let size = uf.component_size(oid);
                    let max_norm = uf.component_max_norm(oid);
                    match (prev_origin_size, prev_origin_max_norm) {
                        (Some(ps), Some(pm)) if size == ps && max_norm == pm => {
                            strips_without_growth += 1;
                        }
                        _ => {
                            strips_without_growth = 0;
                            prev_origin_size = Some(size);
                            prev_origin_max_norm = Some(max_norm);
                        }
                    }
                    if strips_without_growth >= self.patience {
                        early_terminated = true;
                        break;
                    }
                }
                strip_skip_stats.push((strips_processed, 0, 0, 0));
                b_pos += strip_height;
                continue;
            }

            // Assign global UF IDs sequentially for deterministic strip-local ordering.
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

            // Populate strip-local grid.
            for (i, &(a, b)) in primes.iter().enumerate() {
                let gi = a as usize * sh + (b - b_start) as usize;
                grid[gi] = i as u32;
            }

            // --- Cross-strip connectivity FIRST (sequential) ---
            if !active_boundary.is_empty() {
                let mut boundary_map: HashMap<(u64, u64), usize> =
                    HashMap::with_capacity(active_boundary.len());
                for &(a, b, id) in &active_boundary {
                    boundary_map.entry((a, b)).or_insert(id);
                }

                for (i, &(a, b)) in primes.iter().enumerate() {
                    if b >= b_pos + k_ceil {
                        continue;
                    }
                    let (images, img_count) = d4_images(a as i64, b as i64);
                    for idx in 0..img_count {
                        let (ix, iy) = images[idx];
                        for &(dx, dy) in &offsets_same {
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
                            if let Some(&bid) = boundary_map.get(&(ca, cb)) {
                                uf.union(ids[i], bid);
                            }
                        }
                    }
                }
            }

            // Special pass for origin prime (1,1): cross-parity offsets.
            if b_start <= 1 && 1 < b_end {
                let origin_gi = 1usize * sh + (1 - b_start as usize);
                let origin_val = grid[origin_gi];
                if origin_val != EMPTY {
                    let origin_idx = origin_val as usize;
                    let (images, img_count) = d4_images(1, 1);
                    for idx in 0..img_count {
                        let (ix, iy) = images[idx];
                        for &(dx, dy) in &offsets_cross {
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
                            if cb >= b_start && cb < b_end {
                                let gi = ca as usize * sh + (cb - b_start) as usize;
                                let j_val = grid[gi];
                                if j_val != EMPTY {
                                    let j = j_val as usize;
                                    if j != origin_idx {
                                        uf.union(ids[origin_idx], ids[j]);
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Track origin prime.
            if origin_id.is_none() && b_start <= 1 && 1 < b_end {
                let origin_gi = 1usize * sh + (1 - b_start as usize);
                let origin_val = grid[origin_gi];
                if origin_val != EMPTY {
                    origin_id = Some(ids[origin_val as usize]);
                }
            }

            // Refresh global dominant root after cross-strip merges.
            if let Some(gd_id) = global_dominant_id {
                let current_size = uf.component_size(gd_id);
                if current_size > global_dominant_size {
                    global_dominant_size = current_size;
                }
            }

            if is_dominant.len() < n {
                is_dominant.resize_with(n, || AtomicBool::new(false));
            }
            for flag in &is_dominant[..n] {
                flag.store(false, Ordering::Relaxed);
            }

            let strip_skipped;
            let strip_checked;

            // --- Within-strip two-phase Afforest (parallel) ---
            if let Some(gd_id) = global_dominant_id.filter(|_| global_dominant_size > 0) {
                let skipped_counter = AtomicUsize::new(0);
                let checked_counter = AtomicUsize::new(0);

                // Phase A: sample 3 offsets and mark dominant-connected primes.
                primes.par_iter().enumerate().for_each(|(i, &(a, b))| {
                    let (images, img_count) = d4_images(a as i64, b as i64);
                    let mut found_dominant = false;

                    'outer: for idx in 0..img_count {
                        let (ix, iy) = images[idx];
                        for &(dx, dy) in sample_offsets {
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
                            if cb >= b_start && cb < b_end {
                                let gi = ca as usize * sh + (cb - b_start) as usize;
                                let j_val = grid[gi];
                                if j_val != EMPTY {
                                    let j = j_val as usize;
                                    if j != i {
                                        uf.union(ids[i], ids[j]);
                                    }
                                }
                            }

                            if uf.find(gd_id) == uf.find(ids[i]) {
                                found_dominant = true;
                                break 'outer;
                            }
                        }
                    }

                    if !found_dominant && uf.find(gd_id) == uf.find(ids[i]) {
                        found_dominant = true;
                    }

                    if found_dominant {
                        is_dominant[i].store(true, Ordering::Relaxed);
                        skipped_counter.fetch_add(1, Ordering::Relaxed);
                    }
                });

                // Phase B: full check only for non-dominant primes.
                primes.par_iter().enumerate().for_each(|(i, &(a, b))| {
                    if is_dominant[i].load(Ordering::Relaxed) {
                        return;
                    }

                    // Re-check dominant status in case transitive unions changed it.
                    if uf.find(gd_id) == uf.find(ids[i]) {
                        is_dominant[i].store(true, Ordering::Relaxed);
                        skipped_counter.fetch_add(1, Ordering::Relaxed);
                        return;
                    }

                    checked_counter.fetch_add(1, Ordering::Relaxed);

                    let (images, img_count) = d4_images(a as i64, b as i64);
                    for idx in 0..img_count {
                        let (ix, iy) = images[idx];
                        for &(dx, dy) in &offsets_same {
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
                            if cb >= b_start && cb < b_end {
                                let gi = ca as usize * sh + (cb - b_start) as usize;
                                let j_val = grid[gi];
                                if j_val != EMPTY {
                                    let j = j_val as usize;
                                    if j != i {
                                        uf.union(ids[i], ids[j]);
                                    }
                                }
                            }
                        }
                    }
                });

                strip_skipped = skipped_counter.load(Ordering::Relaxed);
                strip_checked = checked_counter.load(Ordering::Relaxed);
            } else {
                // No dominant yet: full within-strip check.
                primes.par_iter().enumerate().for_each(|(i, &(a, b))| {
                    let (images, img_count) = d4_images(a as i64, b as i64);
                    for idx in 0..img_count {
                        let (ix, iy) = images[idx];
                        for &(dx, dy) in &offsets_same {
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
                            if cb >= b_start && cb < b_end {
                                let gi = ca as usize * sh + (cb - b_start) as usize;
                                let j_val = grid[gi];
                                if j_val != EMPTY {
                                    let j = j_val as usize;
                                    if j != i {
                                        uf.union(ids[i], ids[j]);
                                    }
                                }
                            }
                        }
                    }
                });

                strip_skipped = 0;
                strip_checked = n;
            }

            // --- Update global dominant tracking ---
            if let Some(gd_id) = global_dominant_id {
                let gd_size = uf.component_size(gd_id);
                if gd_size > global_dominant_size {
                    global_dominant_size = gd_size;
                }
            }

            let mut strip_roots: HashMap<usize, usize> = HashMap::new();
            for (i, &id) in ids.iter().enumerate() {
                strip_roots.entry(uf.find(id)).or_insert(i);
            }

            for &rep_idx in strip_roots.values() {
                let full_size = uf.component_size(ids[rep_idx]);
                if full_size > global_dominant_size {
                    global_dominant_size = full_size;
                    global_dominant_id = Some(ids[rep_idx]);
                }
            }

            if global_dominant_id.is_none() && !ids.is_empty() {
                let mut best_id = ids[0];
                let mut best_size = uf.component_size(ids[0]);
                for &id in &ids[1..] {
                    let sz = uf.component_size(id);
                    if sz > best_size {
                        best_size = sz;
                        best_id = id;
                    }
                }
                global_dominant_id = Some(best_id);
                global_dominant_size = best_size;
            }

            total_pass2_skipped += strip_skipped;
            total_pass2_checked += strip_checked;
            strip_skip_stats.push((strips_processed, n, strip_skipped, strip_checked));

            // Save this strip's top boundary.
            active_boundary.extend(
                primes
                    .iter()
                    .enumerate()
                    .filter(|(_, &(_, b))| b + k_ceil >= b_end)
                    .map(|(i, &(a, b))| (a, b, ids[i])),
            );

            // Clear grid.
            for &(a, b) in &primes {
                let gi = a as usize * sh + (b - b_start) as usize;
                grid[gi] = EMPTY;
            }

            // Early termination check.
            if let Some(oid) = origin_id {
                let size = uf.component_size(oid);
                let max_norm = uf.component_max_norm(oid);
                match (prev_origin_size, prev_origin_max_norm) {
                    (Some(ps), Some(pm)) if size == ps && max_norm == pm => {
                        strips_without_growth += 1;
                    }
                    _ => {
                        strips_without_growth = 0;
                        prev_origin_size = Some(size);
                        prev_origin_max_norm = Some(max_norm);
                    }
                }
                if strips_without_growth >= self.patience {
                    early_terminated = true;
                    break;
                }
            }

            b_pos += strip_height;

            if strips_processed % 100 == 0 {
                let origin_size = origin_id.map(|oid| uf.component_size(oid)).unwrap_or(0);
                let total_p2 = total_pass2_skipped + total_pass2_checked;
                let rate = if total_p2 > 0 {
                    total_pass2_skipped as f64 / total_p2 as f64 * 100.0
                } else {
                    0.0
                };
                eprintln!(
                    "  strip {}/{}: b={}, primes={}, origin_size={}, skip_rate={:.1}%, elapsed={:.2}s",
                    strips_processed,
                    total_strips,
                    b_pos,
                    total_primes,
                    origin_size,
                    rate,
                    start.elapsed().as_secs_f64()
                );
            }
        }

        let time_elapsed = start.elapsed();

        match origin_id {
            Some(oid) => {
                let size = uf.exact_component_size(oid);
                let max_norm = uf.exact_component_max_norm(oid);
                let trapped = early_terminated || (max_norm as f64) < (norm_bound as f64) * 0.9;

                UltimateBfsResult {
                    trapped,
                    early_terminated,
                    origin_component_size: size,
                    max_norm_reached: max_norm,
                    strips_processed,
                    total_strips,
                    total_primes,
                    time_elapsed,
                    strip_skip_stats,
                    total_pass2_skipped,
                    total_pass2_checked,
                }
            }
            None => UltimateBfsResult {
                trapped: true,
                early_terminated,
                origin_component_size: 0,
                max_norm_reached: 0,
                strips_processed,
                total_strips,
                total_primes,
                time_elapsed,
                strip_skip_stats,
                total_pass2_skipped,
                total_pass2_checked,
            },
        }
    }
}
