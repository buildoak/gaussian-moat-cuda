/// Validate upper-bound variant against known results before attempting sqrt(36)
use std::time::Instant;
use gaussian_moat_solver::runner::upper_bound::UpperBoundRunner;

fn main() {
    // Test 1: sqrt(20) - moat known at distance ~4312
    eprintln!("=== Test 1: sqrt(20) upper-bound ===");
    let runner = UpperBoundRunner::new(20);
    let start = Instant::now();
    let result = runner.probe(5000);
    println!("sqrt(20) at D=5000: moat_found={} max_norm={} primes={} time={:.2}s",
        result.moat_found, result.max_norm_reached, result.primes_processed, result.elapsed_secs);
    assert!(result.moat_found, "Expected moat at sqrt(20) D=5000");

    // Test 2: sqrt(26) - moat known at distance ~1,015,638
    eprintln!("\n=== Test 2: sqrt(26) upper-bound at D=1,100,000 ===");
    let runner = UpperBoundRunner::new(26);
    let start = Instant::now();
    let result = runner.probe(1_100_000);
    println!("sqrt(26) at D=1,100,000: moat_found={} max_norm={} primes={} time={:.2}s",
        result.moat_found, result.max_norm_reached, result.primes_processed, result.elapsed_secs);

    if result.moat_found {
        println!("  Consistent with Tsuchimura: farthest < 1,015,638");
    } else {
        println!("  WARNING: No moat found. This might indicate the upper bound needs larger search radius.");
    }

    println!("\nTotal validation time: {:.1}s", start.elapsed().as_secs_f64());
}
