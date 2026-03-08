//! Benchmark after quick-win optimization trio:
//! 1. Parity filter on neighbor offsets (~2x fewer checks)
//! 2. d4_images stack array (eliminate Vec allocation)
//! 3. Strip-local 2D array replacing HashMap (O(1) lookups)
//!
//! Runs correctness checks + timing at increasing norms.
//!
//! Usage: cargo run --release --example optimized_bench

use std::time::Instant;
use tui_gaussian_moat_optimized::compute::bfs_segmented::SegmentedBfs;
use tui_gaussian_moat_optimized::compute::hk_segmented::HkSegmentedBfs;

struct BenchResult {
    label: &'static str,
    k: f64,
    norm_bound: u64,
    bfs_secs: f64,
    hk_secs: f64,
    bfs_size: usize,
    hk_size: usize,
    bfs_max_norm: u64,
    hk_max_norm: u64,
    matched: bool,
    expected_size: Option<usize>,
    correct: bool,
}

fn bench_at(
    label: &'static str,
    norm_bound: u64,
    k: f64,
    strip_height: u64,
    expected_size: Option<usize>,
) -> BenchResult {
    println!(
        "\n=== {} : k={}, norm={:.0e}, strip_height={} ===",
        label,
        k,
        norm_bound as f64,
        strip_height
    );

    let start = Instant::now();
    let bfs = SegmentedBfs::new(norm_bound, strip_height, k);
    let bfs_result = bfs.run();
    let bfs_secs = start.elapsed().as_secs_f64();

    let start = Instant::now();
    let hk = HkSegmentedBfs::new(norm_bound, strip_height, k);
    let hk_result = hk.run();
    let hk_secs = start.elapsed().as_secs_f64();

    let matched = bfs_result.origin_component_size == hk_result.origin_component_size
        && bfs_result.max_norm_reached == hk_result.max_norm_reached;

    let correct = match expected_size {
        Some(expected) => bfs_result.origin_component_size == expected,
        None => true,
    };

    println!(
        "  BFS: size={}, max_norm={}, time={:.3}s",
        bfs_result.origin_component_size, bfs_result.max_norm_reached, bfs_secs
    );
    println!(
        "  HK:  size={}, max_norm={}, time={:.3}s",
        hk_result.origin_component_size, hk_result.max_norm_reached, hk_secs
    );
    println!(
        "  BFS/HK match: {}  Correctness: {}",
        if matched { "YES" } else { "NO" },
        if correct { "PASS" } else { "FAIL" }
    );

    BenchResult {
        label,
        k,
        norm_bound,
        bfs_secs,
        hk_secs,
        bfs_size: bfs_result.origin_component_size,
        hk_size: hk_result.origin_component_size,
        bfs_max_norm: bfs_result.max_norm_reached,
        hk_max_norm: hk_result.max_norm_reached,
        matched,
        expected_size,
        correct,
    }
}

fn main() {
    println!("=========================================================");
    println!("  Quick-Win Trio: Optimized Benchmark");
    println!("  Parity filter + stack d4_images + 2D array lookup");
    println!("=========================================================");

    // Baselines (pre-optimization, for reference):
    // k=5.099, 1e7:  BFS 2.8s,   HK 2.8s
    // k=5.099, 1e8:  BFS 27.5s,  HK 27.5s
    // k=5.099, 1e9:  BFS 286s,   HK 286s

    let total_start = Instant::now();

    let results = vec![
        bench_at("Correctness k=2", 1_000_000, 2.0, 500, Some(92)),
        bench_at("Correctness k=3", 10_000_000, 3.0, 500, Some(380)),
        bench_at("Bench 1e7", 10_000_000, 5.099, 500, None),
        bench_at("Bench 1e8", 100_000_000, 5.099, 1000, Some(2_858_044)),
        bench_at("Bench 1e9", 1_000_000_000, 5.099, 1000, None),
    ];

    let total_secs = total_start.elapsed().as_secs_f64();

    println!("\n=========================================================");
    println!("  RESULTS SUMMARY");
    println!("=========================================================");
    println!(
        "{:<18} {:<6} {:<10} {:<10} {:<10} {:<10} {:<8} {:<8}",
        "Label", "k", "norm", "BFS(s)", "HK(s)", "size", "match", "correct"
    );
    println!("{}", "-".repeat(90));

    for r in &results {
        println!(
            "{:<18} {:<6.3} {:<10.0e} {:<10.3} {:<10.3} {:<10} {:<8} {:<8}",
            r.label,
            r.k,
            r.norm_bound as f64,
            r.bfs_secs,
            r.hk_secs,
            r.hk_size,
            if r.matched { "YES" } else { "NO" },
            if r.correct { "PASS" } else { "FAIL" }
        );
    }

    println!("{}", "-".repeat(90));

    // Speedup comparison vs baselines.
    println!("\n--- Speedup vs Pre-Optimization Baselines ---");
    let baselines = [
        ("k=5.099 @ 1e7", 2.8),
        ("k=5.099 @ 1e8", 27.5),
        ("k=5.099 @ 1e9", 286.0),
    ];
    let bench_results: Vec<&BenchResult> = results
        .iter()
        .filter(|r| r.k > 5.0 && r.k < 5.2)
        .collect();

    for (i, (label, baseline)) in baselines.iter().enumerate() {
        if i < bench_results.len() {
            let r = bench_results[i];
            println!(
                "  {}: BFS {:.1}s -> {:.3}s ({:.1}x), HK {:.1}s -> {:.3}s ({:.1}x)",
                label,
                baseline,
                r.bfs_secs,
                baseline / r.bfs_secs,
                baseline,
                r.hk_secs,
                baseline / r.hk_secs
            );
        }
    }

    println!("\nTotal benchmark time: {:.1}s", total_secs);

    let all_correct = results.iter().all(|r| r.correct && r.matched);
    if all_correct {
        println!("\nALL CHECKS PASSED.");
    } else {
        println!("\nSOME CHECKS FAILED.");
        std::process::exit(1);
    }
}
