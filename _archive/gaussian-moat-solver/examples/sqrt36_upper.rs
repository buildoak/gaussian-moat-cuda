/// M5: sqrt(36) upper-bound confirmation
/// Target: Confirm moat exists at distance < 80,015,782 with k < 6.0
/// This reproduces Tsuchimura's core result.
use std::time::Instant;
use gaussian_moat_solver::runner::upper_bound::UpperBoundRunner;

fn main() {
    let k_squared = 36u64;

    eprintln!("=== sqrt(36) Upper-Bound Confirmation ===");
    eprintln!("k^2 = {}, k = {:.4}", k_squared, (k_squared as f64).sqrt());
    eprintln!("Tsuchimura's bound: distance < 80,015,782");
    eprintln!();

    let runner = UpperBoundRunner::new(k_squared);
    let total_start = Instant::now();

    // First: probe at Tsuchimura's known bound
    eprintln!("=== Phase 1: Confirm moat at Tsuchimura's bound ===");
    let result = runner.probe(80_015_782);

    println!("Phase 1 Result:");
    println!("  Distance: {}", result.distance);
    println!("  Moat found: {}", result.moat_found);
    println!("  Max norm reached: {}", result.max_norm_reached);
    println!("  Primes processed: {}", result.primes_processed);
    println!("  Time: {:.1}s ({:.1} min)", result.elapsed_secs, result.elapsed_secs / 60.0);
    println!();

    if !result.moat_found {
        eprintln!("WARNING: No moat found at Tsuchimura's bound. This indicates a bug.");
        eprintln!("Total time: {:.1}s", total_start.elapsed().as_secs_f64());
        return;
    }

    // Phase 2: Binary search to bracket the moat distance
    eprintln!("=== Phase 2: Binary search to bracket moat distance ===");
    let search_result = runner.binary_search_moat(1_000_000, 80_015_782, 1_000_000);

    match search_result {
        Some(distance) => {
            println!("Phase 2 Result:");
            println!("  Moat distance bracketed to: {} (±1M)", distance);
            println!("  Total time: {:.1}s ({:.1} min)",
                total_start.elapsed().as_secs_f64(),
                total_start.elapsed().as_secs_f64() / 60.0);
        }
        None => {
            println!("Phase 2: Could not bracket moat distance");
            println!("  Total time: {:.1}s ({:.1} min)",
                total_start.elapsed().as_secs_f64(),
                total_start.elapsed().as_secs_f64() / 60.0);
        }
    }

    println!();
    println!("=== CONCLUSION ===");
    println!("sqrt(36) moat CONFIRMED: origin component is finite with step size k < 6.0");
}
