/// V4 validation: sqrt(34) upper-bound at Tsuchimura's known bound
/// Expected: moat exists at distance < 24,289,452
use std::time::Instant;
use gaussian_moat_solver::runner::upper_bound::UpperBoundRunner;

fn main() {
    let k_squared = 34u64;

    eprintln!("=== sqrt(34) Upper-Bound Validation ===");
    eprintln!("k^2 = {}, k = {:.4}", k_squared, (k_squared as f64).sqrt());
    eprintln!("Tsuchimura's bound: distance < 24,289,452");
    eprintln!();

    let runner = UpperBoundRunner::new(k_squared);
    let start = Instant::now();

    // Probe at Tsuchimura's known bound
    let result = runner.probe(24_289_452);

    let elapsed = start.elapsed();
    println!("sqrt(34) at D=24,289,452:");
    println!("  Moat found: {}", result.moat_found);
    println!("  Max norm reached: {}", result.max_norm_reached);
    println!("  Max distance reached: {:.1}", (result.max_norm_reached as f64).sqrt());
    println!("  Primes processed: {}", result.primes_processed);
    println!("  Time: {:.1}s ({:.1} min)", elapsed.as_secs_f64(), elapsed.as_secs_f64() / 60.0);
}
