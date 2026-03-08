use std::collections::HashMap;
use std::time::{Duration, Instant};

use tui_gaussian_moat_optimized::compute::donut_block_sieve::DonutBlockSieve;
use tui_gaussian_moat_optimized::compute::segmented_sieve::{Strip, StripSieve};
use tui_gaussian_moat_optimized::compute::union_find::UnionFind;

const K: f64 = 5.099;
const NORM_BOUND: u64 = 10_000_000;
const STRIP_HEIGHT: u64 = 500;

#[derive(Debug, Clone)]
struct BfsRunResult {
    trapped: bool,
    origin_component_size: usize,
    max_norm_reached: u64,
    strips_processed: u64,
    total_primes: usize,
}

trait StripSieveApi {
    fn radius(&self) -> u64;
    fn max_b(&self) -> u64;
    fn generate_strip(&self, b_start: u64) -> Strip;
}

impl StripSieveApi for StripSieve {
    fn radius(&self) -> u64 {
        self.radius()
    }

    fn max_b(&self) -> u64 {
        self.max_b()
    }

    fn generate_strip(&self, b_start: u64) -> Strip {
        self.generate_strip(b_start)
    }
}

impl StripSieveApi for DonutBlockSieve {
    fn radius(&self) -> u64 {
        self.radius()
    }

    fn max_b(&self) -> u64 {
        self.max_b()
    }

    fn generate_strip(&self, b_start: u64) -> Strip {
        self.generate_strip(b_start)
    }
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

fn run_bfs_with_sieve<S: StripSieveApi>(
    sieve: &S,
    norm_bound: u64,
    strip_height: u64,
    k: f64,
) -> BfsRunResult {
    let k_ceil = k.ceil() as u64;
    let k_sq = k * k;
    let radius = sieve.radius();
    let offsets = precompute_offsets(k);

    let mut uf = UnionFind::new(0);
    let mut origin_id: Option<usize> = None;
    let mut total_primes = 0usize;
    let mut strips_processed = 0u64;

    // Prior-strip points that can still connect to upcoming strips.
    let mut active_boundary: Vec<(u64, u64, usize)> = Vec::new();

    let max_b = sieve.max_b();
    let mut b_pos = 0u64;

    while b_pos <= max_b {
        let strip = sieve.generate_strip(b_pos);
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
    }

    match origin_id {
        Some(oid) => {
            let size = uf.component_size(oid);
            let max_norm = uf.component_max_norm(oid);
            let trapped = (max_norm as f64) < (norm_bound as f64) * 0.9;

            BfsRunResult {
                trapped,
                origin_component_size: size,
                max_norm_reached: max_norm,
                strips_processed,
                total_primes,
            }
        }
        None => BfsRunResult {
            trapped: true,
            origin_component_size: 0,
            max_norm_reached: 0,
            strips_processed,
            total_primes,
        },
    }
}

fn run_with_strip_sieve(norm_bound: u64, strip_height: u64, k: f64) -> BfsRunResult {
    let sieve = StripSieve::new(norm_bound, strip_height);
    run_bfs_with_sieve(&sieve, norm_bound, strip_height, k)
}

fn run_with_donut_block_sieve(norm_bound: u64, strip_height: u64, k: f64) -> BfsRunResult {
    let sieve = DonutBlockSieve::new(norm_bound, strip_height);
    run_bfs_with_sieve(&sieve, norm_bound, strip_height, k)
}

fn print_backend_result(name: &str, elapsed: Duration, result: &BfsRunResult) {
    println!(
        "{name}: {:.3}s | trapped={} | origin_size={} | max_norm={} | strips={} | primes={}",
        elapsed.as_secs_f64(),
        result.trapped,
        result.origin_component_size,
        result.max_norm_reached,
        result.strips_processed,
        result.total_primes
    );
}

fn main() {
    println!(
        "Segmented BFS sieve backend benchmark (k={}, norm_bound={}, strip_height={})",
        K, NORM_BOUND, STRIP_HEIGHT
    );

    let strip_start = Instant::now();
    let strip_result = run_with_strip_sieve(NORM_BOUND, STRIP_HEIGHT, K);
    let strip_elapsed = strip_start.elapsed();

    let donut_start = Instant::now();
    let donut_result = run_with_donut_block_sieve(NORM_BOUND, STRIP_HEIGHT, K);
    let donut_elapsed = donut_start.elapsed();

    print_backend_result("StripSieve", strip_elapsed, &strip_result);
    print_backend_result("DonutBlockSieve", donut_elapsed, &donut_result);

    let speedup = strip_elapsed.as_secs_f64() / donut_elapsed.as_secs_f64();
    println!("Speedup (StripSieve / DonutBlockSieve): {:.3}x", speedup);

    if strip_result.trapped != donut_result.trapped
        || strip_result.origin_component_size != donut_result.origin_component_size
        || strip_result.max_norm_reached != donut_result.max_norm_reached
    {
        println!(
            "Warning: backends produced different BFS outcomes: strip={:?}, donut={:?}",
            strip_result, donut_result
        );
    }
}
