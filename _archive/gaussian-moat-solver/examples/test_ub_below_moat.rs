/// Test: Upper-bound probe at D=3000 for sqrt(20) where moat is at ~4312
/// If D < moat, the origin should grow from D=3000 to ~4312 and then stop
use gaussian_moat_solver::runner::upper_bound::UpperBoundRunner;

fn main() {
    let runner = UpperBoundRunner::new(20);
    
    // Probe at D=3000 (below known moat at 4312)
    println!("Probing sqrt(20) at D=3000 (moat expected at ~4312)...");
    let result = runner.probe(3000);
    println!("  moat_found: {}", result.moat_found);
    println!("  max_norm_reached: {}", result.max_norm_reached);
    println!("  max_distance_reached: {:.1}", (result.max_norm_reached as f64).sqrt());
    println!("  primes_processed: {}", result.primes_processed);
    println!("  elapsed: {:.2}s", result.elapsed_secs);
    println!();
    
    // Probe at D=4000 (below known moat at 4312)
    println!("Probing sqrt(20) at D=4000 (moat expected at ~4312)...");
    let result = runner.probe(4000);
    println!("  moat_found: {}", result.moat_found);
    println!("  max_norm_reached: {}", result.max_norm_reached);
    println!("  max_distance_reached: {:.1}", (result.max_norm_reached as f64).sqrt());
    println!("  primes_processed: {}", result.primes_processed);
    println!("  elapsed: {:.2}s", result.elapsed_secs);
    println!();
    
    // Probe at D=5000 (above moat at 4312 - should detect quickly)
    println!("Probing sqrt(20) at D=5000 (past moat at ~4312)...");
    let result = runner.probe(5000);
    println!("  moat_found: {}", result.moat_found);
    println!("  max_norm_reached: {}", result.max_norm_reached);
    println!("  max_distance_reached: {:.1}", (result.max_norm_reached as f64).sqrt());
    println!("  primes_processed: {}", result.primes_processed);
    println!("  elapsed: {:.2}s", result.elapsed_secs);
}
