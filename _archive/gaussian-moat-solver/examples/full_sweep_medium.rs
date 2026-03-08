use gaussian_moat_solver::connectivity::band_processor::BandProcessor;
use gaussian_moat_solver::sieve::prime_stream::SegmentedPrimeStream;
use std::time::Instant;

fn main() {
    let k_squared = 26u64;
    // Distance 707K -> norm ~5e11
    let norm_bound = 500_000_000_000u64;

    eprintln!("Full sweep: sqrt(26) at norm bound {} (distance ~{:.0})", 
        norm_bound, (norm_bound as f64).sqrt());

    let start = Instant::now();
    let mut stream = SegmentedPrimeStream::new(norm_bound, k_squared);
    let mut processor = BandProcessor::new(k_squared);

    loop {
        match stream.next() {
            Some(prime) => {
                if let Some(result) = processor.process_prime(&prime) {
                    let elapsed = start.elapsed();
                    println!("MOAT FOUND!");
                    println!("  Max distance: {:.1}", result.max_distance_reached);
                    println!("  Primes: {}", result.total_primes);
                    println!("  Time: {:.1}s ({:.1} min)", elapsed.as_secs_f64(), elapsed.as_secs_f64() / 60.0);
                    return;
                }
            }
            None => break,
        }
    }

    let elapsed = start.elapsed();
    let stats = processor.stats();
    println!("NO MOAT within norm {}", norm_bound);
    println!("  Origin distance: {:.1}", (stats.max_norm_in_origin as f64).sqrt());
    println!("  Primes: {}", stats.primes_processed);
    println!("  Time: {:.1}s ({:.1} min)", elapsed.as_secs_f64(), elapsed.as_secs_f64() / 60.0);
}
