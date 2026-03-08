use std::time::Instant;
use tui_gaussian_moat::compute::bfs_cpu::CpuBfs;
use tui_gaussian_moat::compute::bitmap::OctantBitmap;
use tui_gaussian_moat::compute::gaussian_gen::generate_gaussian_primes;
use tui_gaussian_moat::compute::rational_sieve::SegmentedSieve;

fn build_bitmap(norm_bound: u64) -> OctantBitmap {
    let sieve = SegmentedSieve::new();
    let primes = sieve.sieve(norm_bound);
    generate_gaussian_primes(&primes, norm_bound)
}

fn main() {
    let norm_bound = 10_000_000u64; // 10^7
    println!("Building bitmap for norm bound {}...", norm_bound);
    let t = Instant::now();
    let bitmap = build_bitmap(norm_bound);
    println!(
        "Bitmap built in {:?}, {} primes in first octant",
        t.elapsed(),
        bitmap.count()
    );

    let step_sizes = [4.5, 4.9, 5.0, 5.05, 5.09, 5.1, 5.2, 5.5];

    for &k in &step_sizes {
        let t = Instant::now();
        let result = CpuBfs::flood_fill(&bitmap, k, norm_bound);
        let elapsed = t.elapsed();
        println!(
            "k={:.2}: trapped={}, reachable={}, max_norm={}, levels={}, time={:?}",
            k,
            result.trapped,
            result.reachable_count,
            result.max_norm_reached,
            result.levels,
            elapsed
        );
    }
}
