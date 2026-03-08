/// Compare full sweep vs upper-bound at small scale
use gaussian_moat_solver::connectivity::band_processor::BandProcessor;
use gaussian_moat_solver::sieve::prime_stream::SegmentedPrimeStream;
use gaussian_moat_solver::runner::upper_bound::UpperBoundRunner;

fn main() {
    let k_squared = 26u64;
    let norm_bound = 100_000_000u64; // norm 1e8, distance ~10K
    
    // Full sweep
    eprintln!("=== Full Sweep ===");
    let mut stream = SegmentedPrimeStream::new(norm_bound, k_squared);
    let mut processor = BandProcessor::new(k_squared);
    let mut count = 0u64;
    loop {
        match stream.next() {
            Some(prime) => {
                count += 1;
                if let Some(result) = processor.process_prime(&prime) {
                    println!("FULL: Moat at distance {:.1}, primes={}", result.max_distance_reached, result.total_primes);
                    break;
                }
            }
            None => {
                let stats = processor.stats();
                println!("FULL: No moat within norm {}. Origin at distance {:.1}, primes={}", 
                    norm_bound, (stats.max_norm_in_origin as f64).sqrt(), stats.primes_processed);
                break;
            }
        }
    }
    
    // Upper-bound probe at D=5000 (well within the range)
    eprintln!("=== Upper-Bound D=5000 ===");
    let runner = UpperBoundRunner::new(k_squared);
    let result = runner.probe_with_radius(5000, 5000);
    if result.moat_found {
        println!("UB D=5K: Moat at distance {:.1}", (result.max_norm_reached as f64).sqrt());
    } else {
        println!("UB D=5K: No moat. Origin at distance {:.1}", (result.max_norm_reached as f64).sqrt());
    }
    
    // Upper-bound probe at D=1000
    let result2 = runner.probe_with_radius(1000, 9000);
    if result2.moat_found {
        println!("UB D=1K: Moat at distance {:.1}", (result2.max_norm_reached as f64).sqrt());
    } else {
        println!("UB D=1K: No moat. Origin at distance {:.1}", (result2.max_norm_reached as f64).sqrt());
    }
    
    // Upper-bound probe at D=100
    let result3 = runner.probe_with_radius(100, 9900);
    if result3.moat_found {
        println!("UB D=100: Moat at distance {:.1}", (result3.max_norm_reached as f64).sqrt());
    } else {
        println!("UB D=100: No moat. Origin at distance {:.1}", (result3.max_norm_reached as f64).sqrt());
    }
}
