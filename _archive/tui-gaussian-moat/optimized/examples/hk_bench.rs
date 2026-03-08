use std::time::Instant;
use tui_gaussian_moat_optimized::compute::bfs_segmented::SegmentedBfs;
use tui_gaussian_moat_optimized::compute::hk_segmented::HkSegmentedBfs;

fn bench_at(norm_bound: u64, k: f64, strip_height: u64) {
    println!(
        "=== norm={:.0e}, k={}, strip_height={} ===",
        norm_bound as f64, k, strip_height
    );

    let start = Instant::now();
    let bfs = SegmentedBfs::new(norm_bound, strip_height, k);
    let bfs_result = bfs.run();
    let bfs_time = start.elapsed();

    let start = Instant::now();
    let hk = HkSegmentedBfs::new(norm_bound, strip_height, k);
    let hk_result = hk.run();
    let hk_time = start.elapsed();

    println!(
        "  BFS: component={}, max_norm={}, time={:?}",
        bfs_result.origin_component_size, bfs_result.max_norm_reached, bfs_time
    );
    println!(
        "  HK:  component={}, max_norm={}, time={:?}",
        hk_result.origin_component_size, hk_result.max_norm_reached, hk_time
    );

    let match_str = if bfs_result.origin_component_size == hk_result.origin_component_size
        && bfs_result.max_norm_reached == hk_result.max_norm_reached
    {
        "MATCH"
    } else {
        "MISMATCH"
    };
    println!("  Result: {}", match_str);

    if bfs_time.as_nanos() > 0 {
        let speedup = bfs_time.as_secs_f64() / hk_time.as_secs_f64();
        println!("  Speedup: {:.2}x", speedup);
    }
    println!();
}

fn main() {
    bench_at(10_000_000, 5.099, 500);
    bench_at(100_000_000, 5.099, 1000);
}
