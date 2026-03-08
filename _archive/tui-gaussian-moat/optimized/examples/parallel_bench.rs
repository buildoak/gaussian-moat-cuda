use std::time::Instant;
use tui_gaussian_moat_optimized::compute::hk_segmented::HkSegmentedBfs;
use tui_gaussian_moat_optimized::compute::parallel_bfs::ParallelBfs;

fn bench_at(norm_bound: u64, k: f64, strip_height: u64) {
    println!(
        "=== norm={:.0e}, k={}, strip_height={} ===",
        norm_bound as f64, k, strip_height
    );

    let thread_count = rayon::current_num_threads();
    println!("  Rayon threads: {}", thread_count);

    let start = Instant::now();
    let hk = HkSegmentedBfs::new(norm_bound, strip_height, k);
    let hk_result = hk.run();
    let hk_time = start.elapsed();

    let start = Instant::now();
    let par = ParallelBfs::new(norm_bound, strip_height, k);
    let par_result = par.run();
    let par_time = start.elapsed();

    println!(
        "  HK (single):   component={}, max_norm={}, primes={}, time={:?}",
        hk_result.origin_component_size,
        hk_result.max_norm_reached,
        hk_result.total_primes,
        hk_time
    );
    println!(
        "  Parallel:      component={}, max_norm={}, primes={}, time={:?}",
        par_result.origin_component_size,
        par_result.max_norm_reached,
        par_result.total_primes,
        par_time
    );

    let match_str = if par_result.origin_component_size == hk_result.origin_component_size
        && par_result.max_norm_reached == hk_result.max_norm_reached
    {
        "MATCH"
    } else {
        "MISMATCH"
    };
    println!("  Result: {}", match_str);

    if par_time.as_nanos() > 0 {
        let speedup = hk_time.as_secs_f64() / par_time.as_secs_f64();
        println!("  Speedup: {:.2}x (parallel vs single-thread HK)", speedup);
    }
    println!();
}

fn main() {
    println!("Parallel BFS Benchmark");
    println!("======================\n");

    bench_at(10_000_000, 5.099, 500);
    bench_at(100_000_000, 5.099, 1000);
}
