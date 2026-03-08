use std::time::Instant;
use tui_gaussian_moat_optimized::compute::afforest_bfs::AfforestBfs;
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
    let af = AfforestBfs::new(norm_bound, strip_height, k);
    let af_result = af.run();
    let af_time = start.elapsed();

    println!(
        "  HK:       component={}, max_norm={}, time={:?}",
        hk_result.origin_component_size, hk_result.max_norm_reached, hk_time
    );
    println!(
        "  Afforest: component={}, max_norm={}, time={:?}",
        af_result.origin_component_size, af_result.max_norm_reached, af_time
    );

    let match_str = if af_result.origin_component_size == hk_result.origin_component_size
        && af_result.max_norm_reached == hk_result.max_norm_reached
    {
        "MATCH"
    } else {
        "MISMATCH"
    };
    println!("  Result: {}", match_str);

    let total_pass2 = af_result.pass2_primes_skipped + af_result.pass2_primes_checked;
    let skip_rate = if total_pass2 > 0 {
        af_result.pass2_primes_skipped as f64 / total_pass2 as f64 * 100.0
    } else {
        0.0
    };
    println!(
        "  Skip rate: {:.1}% ({} skipped, {} checked of {} total primes)",
        skip_rate,
        af_result.pass2_primes_skipped,
        af_result.pass2_primes_checked,
        af_result.total_primes,
    );

    if hk_time.as_nanos() > 0 {
        let speedup = hk_time.as_secs_f64() / af_time.as_secs_f64();
        println!("  Speedup: {:.2}x", speedup);
    }
    println!();
}

fn main() {
    println!("Afforest BFS vs Standard HK Benchmark\n");
    bench_at(10_000_000, 5.099, 500);
    bench_at(100_000_000, 5.099, 1000);
}
