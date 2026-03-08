use super::donut_block_sieve::DonutBlockSieve;
use super::union_find::UnionFind;
use std::collections::HashMap;
use std::time::{Duration, Instant};

pub struct GlobalAfforestBfs {
    norm_bound: u64,
    strip_height: u64,
    step_size: f64,
    patience: u32,
}

pub struct GlobalAfforestBfsResult {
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

impl GlobalAfforestBfsResult {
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
#[inline(always)]
fn d4_images(a: i64, b: i64) -> ([(i64, i64); 8], usize) {
    if b == 0 {
        let arr = [
            (a, 0),
            (-a, 0),
            (0, a),
            (0, -a),
            (0, 0),
            (0, 0),
            (0, 0),
            (0, 0),
        ];
        (arr, 4)
    } else if a == b {
        let arr = [
            (a, a),
            (-a, a),
            (a, -a),
            (-a, -a),
            (0, 0),
            (0, 0),
            (0, 0),
            (0, 0),
        ];
        (arr, 4)
    } else {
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
#[inline(always)]
fn canonicalize(x: i64, y: i64) -> (u64, u64) {
    let (mut a, mut b) = (x.unsigned_abs(), y.unsigned_abs());
    if a < b {
        std::mem::swap(&mut a, &mut b);
    }
    (a, b)
}

impl GlobalAfforestBfs {
    pub fn new(norm_bound: u64, strip_height: u64, step_size: f64, patience: u32) -> Self {
        Self {
            norm_bound,
            strip_height,
            step_size,
            patience,
        }
    }

    pub fn run(&self) -> GlobalAfforestBfsResult {
        const SAMPLE_COUNT: usize = 3;

        let start = Instant::now();
        let strip_sieve = DonutBlockSieve::new(self.norm_bound, self.strip_height);
        let k = self.step_size;
        let k_ceil = k.ceil() as u64;
        let radius = strip_sieve.radius();
        let norm_bound = self.norm_bound;
        let (offsets_same, offsets_cross) = precompute_offsets(k);
        let sample_offsets: &[(i32, i32)] = &offsets_same[..SAMPLE_COUNT.min(offsets_same.len())];

        let mut uf = UnionFind::new(0);
        let mut origin_id: Option<usize> = None;
        let mut total_primes = 0usize;
        let mut strips_processed = 0u64;
        let mut early_terminated = false;
        let mut total_pass2_skipped = 0usize;
        let mut total_pass2_checked = 0usize;
        let mut strip_skip_stats: Vec<(u64, usize, usize, usize)> = Vec::new();

        // Global dominant component tracking -- the key innovation.
        // After each strip, we record the UF id of the largest component seen so far.
        // On subsequent strips, after cross-strip merges, we re-find() this id to get
        // the current root and use it during the sampling phase to identify primes that
        // are already part of the global giant component.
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
        let mut is_dominant: Vec<bool> = Vec::new();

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
                // Early termination check on empty strips.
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

            // Assign global UF IDs.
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

            // --- Cross-strip connectivity FIRST ---
            // We must merge cross-strip connections before the sampling phase so that
            // the global dominant root is up-to-date for this strip's primes.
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
            if origin_id.is_none() {
                if b_start <= 1 && 1 < b_end {
                    let origin_gi = 1usize * sh + (1 - b_start as usize);
                    let origin_val = grid[origin_gi];
                    if origin_val != EMPTY {
                        origin_id = Some(ids[origin_val as usize]);
                    }
                }
            }

            // --- Refresh global dominant root after cross-strip merges ---
            // The global dominant may have merged with new primes from cross-strip.
            // Re-find its current root and check if its size has grown.
            if let Some(gd_id) = global_dominant_id {
                let current_size = uf.component_size(gd_id);
                if current_size > global_dominant_size {
                    global_dominant_size = current_size;
                }
            }

            // --- Phase 1: Sampling pass ---
            // For the first strip, there's no global dominant yet, so we do full HK.
            // For subsequent strips, we sample 3 same-parity offsets per prime.
            // If any neighbor connects to the global dominant root, mark as dominant.
            is_dominant.clear();
            is_dominant.resize(n, false);

            let mut strip_skipped = 0usize;
            let mut strip_checked = 0usize;

            if global_dominant_id.is_some() && global_dominant_size > 0 {
                // We have a global dominant from previous strips.
                // Get the current root of the global dominant component.
                let gd_root = uf.find(global_dominant_id.unwrap());

                // Sampling: check a few offsets per prime. If any neighbor is in
                // the global dominant component, mark this prime as dominant.
                for i in 0..n {
                    let (a, b) = primes[i];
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
                                        // Union them (even during sampling -- this helps
                                        // propagate dominant membership).
                                        uf.union(ids[i], ids[j]);
                                    }
                                }
                            }
                            // Check if this prime is now connected to global dominant.
                            // We re-find after the union above in case it connected us.
                            let my_root = uf.find(ids[i]);
                            let current_gd = uf.find(gd_root);
                            if my_root == current_gd {
                                found_dominant = true;
                                break 'outer;
                            }
                        }
                    }

                    // Also check: after cross-strip merge, this prime may already be
                    // in the dominant component without sampling.
                    if !found_dominant {
                        let my_root = uf.find(ids[i]);
                        let current_gd = uf.find(gd_root);
                        if my_root == current_gd {
                            found_dominant = true;
                        }
                    }

                    if found_dominant {
                        is_dominant[i] = true;
                        strip_skipped += 1;
                    }
                }

                // Phase 2: Full same-parity check ONLY for non-dominant primes.
                for i in 0..n {
                    // Re-check: the prime might have become dominant through transitive
                    // unions during other primes' sampling/full passes.
                    if !is_dominant[i] {
                        let my_root = uf.find(ids[i]);
                        let current_gd = uf.find(gd_root);
                        if my_root == current_gd {
                            is_dominant[i] = true;
                            strip_skipped += 1;
                            continue;
                        }
                    } else {
                        continue; // Already counted as skipped.
                    }

                    strip_checked += 1;

                    let (a, b) = primes[i];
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
                }
            } else {
                // First strip(s): no global dominant yet. Do full HK raster scan.
                for i in 0..n {
                    let (a, b) = primes[i];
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
                }
                // All primes fully checked in first strip.
                strip_checked = n;
            }

            // --- Update global dominant tracking ---
            // Find the largest component among this strip's primes.
            // We track by *any* representative id, not necessarily root,
            // because roots change. We'll always re-find() before comparing.
            let mut strip_root_counts: HashMap<usize, (usize, usize)> = HashMap::new();
            for (i, &id) in ids.iter().enumerate() {
                let root = uf.find(id);
                let entry = strip_root_counts.entry(root).or_insert((0, i));
                entry.0 += 1;
            }

            // Also count sizes from the full UF (which includes all previous strips).
            // The actual dominant is the one with the largest UF component_size.
            for (&_root, &(_, rep_idx)) in &strip_root_counts {
                let full_size = uf.component_size(ids[rep_idx]);
                if full_size > global_dominant_size {
                    global_dominant_size = full_size;
                    global_dominant_id = Some(ids[rep_idx]);
                }
                // Also check against existing global dominant.
                if let Some(gd_id) = global_dominant_id {
                    let gd_size = uf.component_size(gd_id);
                    if gd_size > global_dominant_size {
                        global_dominant_size = gd_size;
                    }
                }
            }

            // If we haven't set global dominant yet, set it to the largest in this strip.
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
                let origin_max = origin_id.map(|oid| uf.component_max_norm(oid)).unwrap_or(0);
                let total_p2 = total_pass2_skipped + total_pass2_checked;
                let rate = if total_p2 > 0 {
                    total_pass2_skipped as f64 / total_p2 as f64 * 100.0
                } else {
                    0.0
                };
                eprintln!(
                    "  strip {}/{}: b={}, primes={}, origin_size={}, max_norm={}, skip_rate={:.1}%, elapsed={:.2}s",
                    strips_processed, total_strips, b_pos, total_primes,
                    origin_size, origin_max, rate, start.elapsed().as_secs_f64()
                );
            }
        }

        let time_elapsed = start.elapsed();

        match origin_id {
            Some(oid) => {
                let size = uf.component_size(oid);
                let max_norm = uf.component_max_norm(oid);
                let trapped = early_terminated || (max_norm as f64) < (norm_bound as f64) * 0.9;

                GlobalAfforestBfsResult {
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
            None => GlobalAfforestBfsResult {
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
