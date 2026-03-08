use std::time::Instant;
use tui_gaussian_moat_optimized::compute::early_term_bfs::EarlyTermBfs;
use tui_gaussian_moat_optimized::compute::global_afforest_bfs::GlobalAfforestBfs;

fn bench_at(norm_bound: u64, k: f64, strip_height: u64) {
    println!(
        "=== norm={:.0e}, k={}, strip_height={} ===",
        norm_bound as f64, k, strip_height
    );

    let start = Instant::now();
    let oracle = EarlyTermBfs::new(norm_bound, strip_height, k, 1000);
    let oracle_result = oracle.run();
    let oracle_time = start.elapsed();

    let start = Instant::now();
    let ga = GlobalAfforestBfs::new(norm_bound, strip_height, k, 1000);
    let ga_result = ga.run();
    let ga_time = start.elapsed();

    println!(
        "  Oracle (EarlyTermBfs): component={}, max_norm={}, time={:?}",
        oracle_result.origin_component_size, oracle_result.max_norm_reached, oracle_time
    );
    println!(
        "  GlobalAfforest:        component={}, max_norm={}, time={:?}",
        ga_result.origin_component_size, ga_result.max_norm_reached, ga_time
    );

    let match_str = if ga_result.origin_component_size == oracle_result.origin_component_size
        && ga_result.max_norm_reached == oracle_result.max_norm_reached
    {
        "MATCH"
    } else {
        "MISMATCH"
    };
    println!("  Result: {}", match_str);

    println!(
        "  Overall skip rate: {:.1}% ({} skipped, {} checked of {} total primes)",
        ga_result.skip_rate(),
        ga_result.total_pass2_skipped,
        ga_result.total_pass2_checked,
        ga_result.total_primes,
    );

    // Per-strip skip rate summary: show first 5, last 5, and stats.
    let stats = &ga_result.strip_skip_stats;
    let non_empty: Vec<_> = stats.iter().filter(|s| s.1 > 0).collect();
    if !non_empty.is_empty() {
        println!("  Per-strip skip rates (non-empty strips):");
        let show_count = 5;
        for s in non_empty.iter().take(show_count) {
            let total = s.2 + s.3;
            let rate = if total > 0 {
                s.2 as f64 / total as f64 * 100.0
            } else {
                0.0
            };
            println!(
                "    strip {:>4}: {:>6} primes, skip={:.1}% ({} skipped, {} checked)",
                s.0, s.1, rate, s.2, s.3
            );
        }
        if non_empty.len() > show_count * 2 {
            println!("    ...");
        }
        if non_empty.len() > show_count {
            for s in non_empty.iter().rev().take(show_count).rev() {
                let total = s.2 + s.3;
                let rate = if total > 0 {
                    s.2 as f64 / total as f64 * 100.0
                } else {
                    0.0
                };
                println!(
                    "    strip {:>4}: {:>6} primes, skip={:.1}% ({} skipped, {} checked)",
                    s.0, s.1, rate, s.2, s.3
                );
            }
        }

        // Summary statistics for strips 5+.
        let late_strips: Vec<_> = non_empty.iter().skip(5).collect();
        if !late_strips.is_empty() {
            let total_skipped: usize = late_strips.iter().map(|s| s.2).sum();
            let total_checked: usize = late_strips.iter().map(|s| s.3).sum();
            let total = total_skipped + total_checked;
            let rate = if total > 0 {
                total_skipped as f64 / total as f64 * 100.0
            } else {
                0.0
            };
            println!(
                "  Strips 6+: aggregate skip rate = {:.1}% ({} strips)",
                rate,
                late_strips.len()
            );
        }
    }

    if oracle_time.as_nanos() > 0 {
        let speedup = oracle_time.as_secs_f64() / ga_time.as_secs_f64();
        println!("  Speedup: {:.2}x", speedup);
    }
    println!();
}

fn main() {
    println!("Global Afforest BFS vs Oracle (EarlyTermBfs) Benchmark\n");
    bench_at(10_000_000, 5.099, 500);
    bench_at(100_000_000, 5.099, 1000);
}
