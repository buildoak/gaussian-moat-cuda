use gaussian_moat_solver::runner::upper_bound::UpperBoundRunner;
use std::time::Instant;

fn main() {
    // Quick test: probe at D=1,000,000 for k^2=26 with small radius
    let runner = UpperBoundRunner::new(26);
    let start = Instant::now();
    
    eprintln!("Probing D=1,000,000 radius=20,000 k^2=26...");
    let result = runner.probe_with_radius(1_000_000, 20_000);
    
    let elapsed = start.elapsed().as_secs_f64();
    println!("moat_found={} max_dist={:.1} primes={} time={:.1}s",
        result.moat_found,
        (result.max_norm_reached as f64).sqrt(),
        result.primes_processed,
        elapsed);
    
    if result.moat_found {
        println!("Moat at distance {:.1} after {} primes", 
            (result.max_norm_reached as f64).sqrt(), result.primes_processed);
    }
}
