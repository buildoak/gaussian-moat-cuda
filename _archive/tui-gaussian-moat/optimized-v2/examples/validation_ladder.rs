//! Validation ladder: DonutBlockSieve-backed SegmentedBfs at increasing norms.
//!
//! Runs BFS moat searches at increasing scale, verifying correctness against
//! known reference values and collecting wall-clock timing data for scaling
//! projections.
//!
//! Usage: cargo run --release --example validation_ladder

use std::time::Instant;
use tui_gaussian_moat_optimized::compute::bfs_segmented::{SegmentedBfs, SegmentedBfsResult};

/// A single rung in the validation ladder.
struct Rung {
    label: &'static str,
    k: f64,
    norm_bound: u64,
    strip_height: u64,
    /// Expected origin component size. None = no check (just run).
    expected_size: Option<usize>,
    /// If true, the origin component should be trapped (max_norm << norm_bound).
    /// If false, it should still be growing (max_norm near norm_bound).
    expect_trapped: Option<bool>,
}

struct RungResult {
    label: &'static str,
    k: f64,
    norm_bound: u64,
    passed: bool,
    wall_secs: f64,
    origin_size: usize,
    max_norm: u64,
    total_primes: usize,
    strips: u64,
    trapped: bool,
    failure_reason: Option<String>,
}

fn run_rung(rung: &Rung) -> RungResult {
    println!();
    println!(
        "=== {} : k={}, norm_bound={:.0e}, strip_height={} ===",
        rung.label, rung.k, rung.norm_bound as f64, rung.strip_height
    );

    let start = Instant::now();
    let bfs = SegmentedBfs::new(rung.norm_bound, rung.strip_height, rung.k);
    let result: SegmentedBfsResult = bfs.run();
    let wall_secs = start.elapsed().as_secs_f64();

    println!("  origin_component_size = {}", result.origin_component_size);
    println!("  max_norm_reached      = {}", result.max_norm_reached);
    println!("  trapped               = {}", result.trapped);
    println!("  total_primes          = {}", result.total_primes);
    println!("  strips_processed      = {}", result.strips_processed);
    println!("  wall_clock            = {:.3}s", wall_secs);

    let mut passed = true;
    let mut failure_reason: Option<String> = None;

    // Check expected size if provided.
    if let Some(expected) = rung.expected_size {
        if result.origin_component_size != expected {
            passed = false;
            failure_reason = Some(format!(
                "origin_component_size: expected {}, got {}",
                expected, result.origin_component_size
            ));
        }
    }

    // Check trapped status if provided.
    if let Some(expect_trapped) = rung.expect_trapped {
        if result.trapped != expect_trapped {
            passed = false;
            let msg = format!(
                "trapped: expected {}, got {} (max_norm={}, norm_bound={})",
                expect_trapped, result.trapped, result.max_norm_reached, rung.norm_bound
            );
            failure_reason = Some(match failure_reason {
                Some(prev) => format!("{}; {}", prev, msg),
                None => msg,
            });
        }
    }

    let status = if passed { "PASS" } else { "FAIL" };
    println!("  result: {}", status);
    if let Some(ref reason) = failure_reason {
        println!("  reason: {}", reason);
    }

    RungResult {
        label: rung.label,
        k: rung.k,
        norm_bound: rung.norm_bound,
        passed,
        wall_secs,
        origin_size: result.origin_component_size,
        max_norm: result.max_norm_reached,
        total_primes: result.total_primes,
        strips: result.strips_processed,
        trapped: result.trapped,
        failure_reason,
    }
}

fn main() {
    println!("=========================================================");
    println!("  DonutBlockSieve Validation Ladder");
    println!("  SegmentedBfs correctness + timing at increasing norms");
    println!("=========================================================");

    let rungs = vec![
        Rung {
            label: "Rung 1",
            k: 2.0,
            norm_bound: 1_000_000,
            strip_height: 500,
            // k=2 is trapped at max_norm ~2053 with 92 octant primes.
            // At norm 1e6 the result should be identical.
            expected_size: Some(92),
            expect_trapped: Some(true),
        },
        Rung {
            label: "Rung 2",
            k: 3.0,
            norm_bound: 10_000_000,
            strip_height: 500,
            // k=3 is trapped at max_norm ~8737 with 380 octant primes.
            // At norm 1e7 the result should be identical.
            expected_size: Some(380),
            expect_trapped: Some(true),
        },
        Rung {
            label: "Rung 3",
            k: 5.099,
            norm_bound: 100_000_000,
            strip_height: 1000,
            // k=5.099 (sqrt(26)) traps at ~1.8e10. At 1e8 it should NOT
            // be trapped — the component should still be growing.
            expected_size: None,
            expect_trapped: Some(false),
        },
        Rung {
            label: "Rung 4",
            k: 5.099,
            norm_bound: 1_000_000_000,
            strip_height: 1000,
            // At 1e9, still well below the 1.8e10 trapping norm.
            // Component should still be growing.
            expected_size: None,
            expect_trapped: Some(false),
        },
    ];

    let mut results: Vec<RungResult> = Vec::new();
    let mut all_passed = true;

    let total_start = Instant::now();

    for rung in &rungs {
        let result = run_rung(rung);
        if !result.passed {
            all_passed = false;
            println!();
            println!("*** STOPPING: {} failed. ***", result.label);
            results.push(result);
            break;
        }
        results.push(result);
    }

    let total_elapsed = total_start.elapsed().as_secs_f64();

    // Summary table.
    println!();
    println!("=========================================================");
    println!("  SUMMARY");
    println!("=========================================================");
    println!(
        "{:<8} {:<6} {:<12} {:<8} {:<12} {:<12} {:<12} {:<10} {}",
        "Rung",
        "k",
        "norm_bound",
        "status",
        "wall_sec",
        "origin_size",
        "max_norm",
        "primes",
        "trapped"
    );
    println!("{}", "-".repeat(100));

    for r in &results {
        let status = if r.passed { "PASS" } else { "FAIL" };
        println!(
            "{:<8} {:<6.3} {:<12.0e} {:<8} {:<12.3} {:<12} {:<12} {:<10} {}",
            r.label,
            r.k,
            r.norm_bound as f64,
            status,
            r.wall_secs,
            r.origin_size,
            r.max_norm,
            r.total_primes,
            r.trapped,
        );
    }

    println!("{}", "-".repeat(100));
    println!("Total wall clock: {:.3}s", total_elapsed);

    // Scaling projection.
    if results.len() >= 2 {
        println!();
        println!("--- Scaling Analysis ---");
        for window in results.windows(2) {
            let prev = &window[0];
            let curr = &window[1];
            if prev.wall_secs > 0.001 && curr.wall_secs > 0.001 {
                let norm_ratio = curr.norm_bound as f64 / prev.norm_bound as f64;
                let time_ratio = curr.wall_secs / prev.wall_secs;
                let exponent = time_ratio.ln() / norm_ratio.ln();
                println!(
                    "  {} -> {}: norm x{:.0}, time x{:.1}, scaling exponent ~{:.2}",
                    prev.label, curr.label, norm_ratio, time_ratio, exponent
                );
            }
        }

        // Project to 2e10 from the last result.
        if let Some(last) = results.last() {
            if last.norm_bound < 20_000_000_000 && last.wall_secs > 0.001 {
                let target = 20_000_000_000u64;
                let ratio = target as f64 / last.norm_bound as f64;
                // Use last observed scaling exponent or default ~1.1
                let exponent = if results.len() >= 2 {
                    let prev = &results[results.len() - 2];
                    let nr = last.norm_bound as f64 / prev.norm_bound as f64;
                    let tr = last.wall_secs / prev.wall_secs;
                    tr.ln() / nr.ln()
                } else {
                    1.1
                };
                let projected_secs = last.wall_secs * ratio.powf(exponent);
                let projected_mins = projected_secs / 60.0;
                let projected_hours = projected_secs / 3600.0;
                println!();
                println!(
                    "  Projection to norm 2e10 (from {} @ {:.0e}):",
                    last.label, last.norm_bound as f64
                );
                println!(
                    "    Using scaling exponent {:.2}: {:.0}s = {:.1}min = {:.2}hr",
                    exponent, projected_secs, projected_mins, projected_hours
                );
            }
        }
    }

    println!();
    if all_passed {
        println!("ALL RUNGS PASSED.");
    } else {
        println!("VALIDATION FAILED.");
        std::process::exit(1);
    }
}
