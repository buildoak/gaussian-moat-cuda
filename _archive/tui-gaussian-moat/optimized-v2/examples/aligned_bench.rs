use std::time::Instant;
use tui_gaussian_moat_optimized::compute::aligned_bfs::AlignedBfs;
use tui_gaussian_moat_optimized::compute::hk_segmented::HkSegmentedBfs;

fn bench_at(norm_bound: u64, k: f64, strip_height: u64) {
    println!(
        "=== norm={:.0e}, k={}, strip_height={} ===",
        norm_bound as f64, k, strip_height
    );

    let start = Instant::now();
    let hk = HkSegmentedBfs::new(norm_bound, strip_height, k);
    let hk_result = hk.run();
    let hk_time = start.elapsed();

    let start = Instant::now();
    let aligned = AlignedBfs::new(norm_bound, strip_height, k);
    let aligned_result = aligned.run();
    let aligned_time = start.elapsed();

    println!(
        "  HK:      component={}, max_norm={}, primes={}, time={:?}",
        hk_result.origin_component_size,
        hk_result.max_norm_reached,
        hk_result.total_primes,
        hk_time
    );
    println!(
        "  Aligned: component={}, max_norm={}, primes={}, time={:?}",
        aligned_result.origin_component_size,
        aligned_result.max_norm_reached,
        aligned_result.total_primes,
        aligned_time
    );

    let match_str = if hk_result.origin_component_size == aligned_result.origin_component_size
        && hk_result.max_norm_reached == aligned_result.max_norm_reached
    {
        "MATCH"
    } else {
        "MISMATCH"
    };
    println!("  Result: {}", match_str);

    if hk_time.as_nanos() > 0 {
        let speedup = hk_time.as_secs_f64() / aligned_time.as_secs_f64();
        println!("  Speedup (HK/Aligned): {:.3}x", speedup);
    }
    println!();
}

fn main() {
    println!("Row-aligned BFS memory layout benchmark");
    println!("Cache line = 64 bytes = 16 x u32");
    println!("Layout: b-major with padded rows vs a-major\n");

    bench_at(10_000, 2.0, 50);
    bench_at(100_000, 3.0, 100);
    bench_at(1_000_000, 5.099, 200);
    bench_at(10_000_000, 5.099, 500);
    bench_at(100_000_000, 5.099, 1000);
}
