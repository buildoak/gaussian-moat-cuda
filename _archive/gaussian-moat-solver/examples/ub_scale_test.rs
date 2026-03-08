use gaussian_moat_solver::runner::upper_bound::UpperBoundRunner;

fn main() {
    let k_squared = 26u64;
    let runner = UpperBoundRunner::new(k_squared);
    
    // Test at increasing D values with fixed radius of 500
    for d in [100_000u64, 200_000, 300_000, 500_000, 700_000, 1_000_000] {
        let result = runner.probe_with_radius(d, 500);
        if result.moat_found {
            let moat_dist = (result.max_norm_reached as f64).sqrt();
            let gap = moat_dist - d as f64;
            println!("D={:>10}: MOAT at {:.1} (gap={:.1} past D), primes={}, time={:.1}s", 
                d, moat_dist, gap, result.primes_processed, result.elapsed_secs);
        } else {
            let max_dist = (result.max_norm_reached as f64).sqrt();
            println!("D={:>10}: No moat. Origin at {:.1}, primes={}, time={:.1}s", 
                d, max_dist, result.primes_processed, result.elapsed_secs);
        }
    }
}
