/// sqrt(26) upper-bound probes to validate moat near Tsuchimura's known distance
/// Expected moat at distance ~1,015,638 (farthest point 943,460 + 376,039i)
use std::time::Instant;
use gaussian_moat_solver::runner::upper_bound::UpperBoundRunner;

fn main() {
    let k_squared = 26u64;
    let runner = UpperBoundRunner::new(k_squared);

    eprintln!("=== sqrt(26) Upper-Bound Validation ===");
    eprintln!("k^2 = {}, k = {:.4}", k_squared, (k_squared as f64).sqrt());
    eprintln!("Expected moat at distance ~1,015,638");
    eprintln!();

    let total_start = Instant::now();

    // Phase 1: Probe at D=1,000,000 with radius 50K
    // D < expected moat (1,015,638), so should find moat within search radius
    eprintln!("=== Phase 1: Probe at D=1,000,000 (radius=50K) ===");
    let result = runner.probe_with_radius(1_000_000, 50_000);
    println!("Phase 1 (D=1M, radius=50K):");
    println!("  Moat found: {}", result.moat_found);
    if result.moat_found {
        println!("  Max norm: {} (distance ~{:.0})", result.max_norm_reached, (result.max_norm_reached as f64).sqrt());
    }
    println!("  Primes: {}", result.primes_processed);
    println!("  Time: {:.1}s", result.elapsed_secs);
    println!();

    // Phase 2: Probe at D=1,010,000 with radius 20K (tighter bracket)
    eprintln!("=== Phase 2: Probe at D=1,010,000 (radius=20K) ===");
    let result2 = runner.probe_with_radius(1_010_000, 20_000);
    println!("Phase 2 (D=1.01M, radius=20K):");
    println!("  Moat found: {}", result2.moat_found);
    if result2.moat_found {
        println!("  Max norm: {} (distance ~{:.0})", result2.max_norm_reached, (result2.max_norm_reached as f64).sqrt());
    }
    println!("  Primes: {}", result2.primes_processed);
    println!("  Time: {:.1}s", result2.elapsed_secs);
    println!();

    // Phase 3: Probe at D=1,016,000 (just past expected moat - behavior changes)
    eprintln!("=== Phase 3: Probe at D=1,016,000 (radius=20K) - past expected moat ===");
    let result3 = runner.probe_with_radius(1_016_000, 20_000);
    println!("Phase 3 (D=1.016M, radius=20K):");
    println!("  Moat found: {}", result3.moat_found);
    if result3.moat_found {
        println!("  Max norm: {} (distance ~{:.0})", result3.max_norm_reached, (result3.max_norm_reached as f64).sqrt());
    }
    println!("  Primes: {}", result3.primes_processed);
    println!("  Time: {:.1}s", result3.elapsed_secs);

    let total = total_start.elapsed();
    println!("\nTotal time: {:.1}s ({:.1} min)", total.as_secs_f64(), total.as_secs_f64() / 60.0);
}
