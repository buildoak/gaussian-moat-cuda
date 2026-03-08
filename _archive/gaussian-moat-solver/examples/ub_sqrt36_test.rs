/// Test upper-bound for sqrt(36) at various D values
use gaussian_moat_solver::connectivity::fullplane_band::FullPlaneBandProcessor;
use gaussian_moat_solver::sieve::prime_stream::SegmentedPrimeStream;
use std::time::Instant;

fn probe(k_squared: u64, distance: u64, search_radius: u64) -> (bool, f64, u64, f64) {
    let k = (k_squared as f64).sqrt();
    let k_ceil = k.ceil() as u64;
    
    let safe_start = distance.saturating_sub(k_ceil + 1);
    let norm_start = (safe_start as u128 * safe_start as u128).min(u64::MAX as u128) as u64;
    let norm_end_dist = distance.saturating_add(search_radius);
    let norm_end = if norm_end_dist < (1u64 << 31) {
        (norm_end_dist as u128 * norm_end_dist as u128).min(u64::MAX as u128) as u64
    } else {
        u64::MAX / 2
    };
    
    let start = Instant::now();
    let mut processor = FullPlaneBandProcessor::new(k_squared, distance);
    let mut stream = SegmentedPrimeStream::new_with_start(norm_start, norm_end, k_squared);
    let mut primes = 0u64;
    
    loop {
        match stream.next() {
            Some(prime) => {
                primes += 1;
                if let Some(moat) = processor.process_prime(&prime) {
                    return (true, moat.max_distance_reached, primes, start.elapsed().as_secs_f64());
                }
            }
            None => {
                let stats = processor.stats();
                return (false, (stats.max_norm_in_origin as f64).sqrt(), primes, start.elapsed().as_secs_f64());
            }
        }
    }
}

fn main() {
    let k_squared = 36u64;
    let k = (k_squared as f64).sqrt();
    
    println!("Full-plane upper-bound test for k^2={} (k={:.3})", k_squared, k);
    println!("Expected moat at distance ~80,015,782");
    println!();
    
    // Quick test at small D values
    for d in [100_000u64, 500_000, 1_000_000, 5_000_000] {
        let radius = 500;
        let (moat, dist, primes, time) = probe(k_squared, d, radius);
        if moat {
            println!("D={:>10}: MOAT at {:.1} (gap={:.1}), primes={}, time={:.1}s", 
                d, dist, dist - d as f64, primes, time);
        } else {
            println!("D={:>10}: No moat. Origin at {:.1}, primes={}, time={:.1}s", 
                d, dist, primes, time);
        }
    }
}
