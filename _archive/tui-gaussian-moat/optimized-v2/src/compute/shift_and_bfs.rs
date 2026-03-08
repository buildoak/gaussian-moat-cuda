use super::donut_block_sieve::DonutBlockSieve;
pub use super::early_term_bfs::EarlyTermBfsResult;
use super::rect_bitmap::RectBitmap;
use super::union_find::UnionFind;
use std::collections::HashMap;
use std::time::Instant;

pub struct ShiftAndBfs {
    norm_bound: u64,
    strip_height: u64,
    step_size: f64,
    patience: u32,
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

impl ShiftAndBfs {
    pub fn new(norm_bound: u64, strip_height: u64, step_size: f64, patience: u32) -> Self {
        Self {
            norm_bound,
            strip_height,
            step_size,
            patience,
        }
    }

    pub fn run(&self) -> EarlyTermBfsResult {
        let start = Instant::now();
        let strip_sieve = DonutBlockSieve::new(self.norm_bound, self.strip_height);
        let k = self.step_size;
        let k_ceil = k.ceil() as u64;
        let radius = strip_sieve.radius();
        let norm_bound = self.norm_bound;
        let (offsets_same, offsets_cross) = precompute_offsets(k);

        let mut uf = UnionFind::new(0);
        let mut origin_id: Option<usize> = None;
        let mut total_primes = 0usize;
        let mut strips_processed = 0u64;
        let mut early_terminated = false;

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

        // Strip-local 2D lookup array: grid[a * sh + (b - b_start)] = local index.
        // u32::MAX = empty sentinel. Allocated once and reused across strips.
        const EMPTY: u32 = u32::MAX;
        let mut grid: Vec<u32> = vec![EMPTY; grid_width * sh];

        while b_pos <= max_b {
            let strip = strip_sieve.generate_strip(b_pos);
            let b_end = strip.b_end;
            let b_start = strip.b_start;
            strips_processed += 1;

            // Collect primes in this strip.
            let primes: Vec<(u64, u64)> = strip.iter_primes().collect();
            let n = primes.len();
            total_primes += n;

            // Any boundary point with b + k_ceil < this strip start can never connect now.
            active_boundary.retain(|&(_, b, _)| b + k_ceil >= b_start);

            if n == 0 {
                if let Some(oid) = origin_id {
                    let size = uf.component_size(oid);
                    let max_norm = uf.component_max_norm(oid);
                    match (prev_origin_size, prev_origin_max_norm) {
                        (Some(prev_size), Some(prev_max))
                            if size == prev_size && max_norm == prev_max =>
                        {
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

            let mut bitmap = RectBitmap::new(grid_width, (b_end - b_start) as usize);

            // Populate strip-local lookup grid and bitmap.
            for (i, &(a, b)) in primes.iter().enumerate() {
                let b_local = (b - b_start) as usize;
                let gi = a as usize * sh + b_local;
                grid[gi] = i as u32;
                bitmap.set(a as usize, b_local);
            }

            // Phase A: bulk same-octant connectivity by shift-AND.
            for &(dx, dy) in &offsets_same {
                let overlap = bitmap.shift_and(dx, dy);
                for (a, b_local) in overlap.iter_set_bits() {
                    let na = a as i64 + dx as i64;
                    let nb_local = b_local as i64 + dy as i64;
                    if na < 0 || nb_local < 0 {
                        continue;
                    }
                    let na = na as usize;
                    let nb_local = nb_local as usize;
                    if na >= grid_width || nb_local >= bitmap.height {
                        continue;
                    }

                    let gi1 = a * sh + b_local;
                    let gi2 = na * sh + nb_local;
                    let i_val = grid[gi1];
                    let j_val = grid[gi2];
                    if i_val != EMPTY && j_val != EMPTY {
                        uf.union(ids[i_val as usize], ids[j_val as usize]);
                    }
                }
            }

            // Phase B: near-diagonal fallback with D4 expansion for reflected matches.
            for (i, &(a, b)) in primes.iter().enumerate() {
                if a - b > k_ceil {
                    continue;
                }
                let (images, img_count) = d4_images(a as i64, b as i64);
                for idx in 0..img_count {
                    let (ix, iy) = images[idx];
                    if ix == a as i64 && iy == b as i64 {
                        continue; // identity already handled in shift-AND phase
                    }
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
                                uf.union(ids[i], ids[j_val as usize]);
                            }
                        }
                    }
                }
            }

            // Special pass for origin prime (1,1): norm=2 has a+b even, so it
            // needs cross-parity offsets to connect to norm>2 neighbors.
            // This runs at most once (when strip contains b=1).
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

            // Cross-strip connectivity: same active-boundary logic as EarlyTermBfs.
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

            // Track origin prime (1,1).
            if origin_id.is_none() {
                if b_start <= 1 && 1 < b_end {
                    let origin_gi = 1usize * sh + (1 - b_start as usize);
                    let origin_val = grid[origin_gi];
                    if origin_val != EMPTY {
                        origin_id = Some(ids[origin_val as usize]);
                    }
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

            // Clear grid entries for this strip (only occupied cells).
            for &(a, b) in &primes {
                let gi = a as usize * sh + (b - b_start) as usize;
                grid[gi] = EMPTY;
            }

            if let Some(oid) = origin_id {
                let size = uf.component_size(oid);
                let max_norm = uf.component_max_norm(oid);
                match (prev_origin_size, prev_origin_max_norm) {
                    (Some(prev_size), Some(prev_max))
                        if size == prev_size && max_norm == prev_max =>
                    {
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

            if strips_processed % 10 == 0 {
                let origin_size = origin_id.map(|oid| uf.component_size(oid)).unwrap_or(0);
                let origin_max = origin_id.map(|oid| uf.component_max_norm(oid)).unwrap_or(0);
                eprintln!(
                    "  strip {}/{}: b={}, primes={}, origin_size={}, max_norm={}, elapsed={:.2}s",
                    strips_processed,
                    total_strips,
                    b_pos,
                    total_primes,
                    origin_size,
                    origin_max,
                    start.elapsed().as_secs_f64()
                );
            }
        }

        let time_elapsed = start.elapsed();

        match origin_id {
            Some(oid) => {
                let size = uf.component_size(oid);
                let max_norm = uf.component_max_norm(oid);
                let trapped = early_terminated || (max_norm as f64) < (norm_bound as f64) * 0.9;

                EarlyTermBfsResult {
                    trapped,
                    early_terminated,
                    origin_component_size: size,
                    max_norm_reached: max_norm,
                    strips_processed,
                    total_strips,
                    total_primes,
                    time_elapsed,
                }
            }
            None => EarlyTermBfsResult {
                trapped: true,
                early_terminated,
                origin_component_size: 0,
                max_norm_reached: 0,
                strips_processed,
                total_strips,
                total_primes,
                time_elapsed,
            },
        }
    }
}
