use gaussian_moat_solver::connectivity::band_processor::BandProcessor;
use gaussian_moat_solver::sieve::prime_stream::SegmentedPrimeStream;
use gaussian_moat_solver::runner::upper_bound::UpperBoundRunner;
use std::time::Instant;

fn main() {
    let k_squared = 26u64;
    
    // Full sweep to norm 4e9 (distance ~63K)
    eprintln!("=== Full Sweep to norm 4e9 ===");
    let start = Instant::now();
    let mut stream = SegmentedPrimeStream::new(4_000_000_000, k_squared);
    let mut processor = BandProcessor::new(k_squared);
    loop {
        match stream.next() {
            Some(prime) => {
                if let Some(result) = processor.process_prime(&prime) {
                    println!("FULL: Moat at distance {:.1}, primes={}, time={:.1}s", 
                        result.max_distance_reached, result.total_primes, start.elapsed().as_secs_f64());
                    return;
                }
            }
            None => {
                let stats = processor.stats();
                println!("FULL: No moat. Origin distance={:.1}, primes={}, time={:.1}s", 
                    (stats.max_norm_in_origin as f64).sqrt(), stats.primes_processed, start.elapsed().as_secs_f64());
                break;
            }
        }
    }
    
    // Now upper-bound at various D values with radius up to same distance
    let runner = UpperBoundRunner::new(k_squared);
    
    for d in [10_000u64, 30_000, 50_000] {
        let radius = 65_000 - d;
        let result = runner.probe_with_radius(d, radius);
        if result.moat_found {
            println!("UB D={}: Moat at distance {:.1}, time={:.1}s", d, (result.max_norm_reached as f64).sqrt(), result.elapsed_secs);
        } else {
            println!("UB D={}: No moat. Origin distance={:.1}, time={:.1}s", d, (result.max_norm_reached as f64).sqrt(), result.elapsed_secs);
        }
    }
}
