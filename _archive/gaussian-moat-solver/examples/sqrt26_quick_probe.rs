use gaussian_moat_solver::connectivity::band_processor::BandProcessor;
use gaussian_moat_solver::sieve::prime_stream::SegmentedPrimeStream;
use std::time::Instant;

fn main() {
    let k_squared = 26u64;
    // Quick probe: norm bound 1e9 to see how far the origin component reaches
    let norm_bound = 1_000_000_000u64;

    eprintln!("Quick probe: sqrt(26) at norm bound {}", norm_bound);
    eprintln!("k = {:.4}", (k_squared as f64).sqrt());

    let start = Instant::now();
    let mut stream = SegmentedPrimeStream::new(norm_bound, k_squared);
    let mut processor = BandProcessor::new(k_squared);

    let mut count = 0u64;

    loop {
        match stream.next() {
            Some(prime) => {
                count += 1;
                if let Some(result) = processor.process_prime(&prime) {
                    let elapsed = start.elapsed();
                    println!("MOAT FOUND!");
                    println!("  Max norm in origin: {}", result.max_norm_reached);
                    println!("  Max distance: {:.1}", result.max_distance_reached);
                    println!("  Primes processed: {}", result.total_primes);
                    println!("  Time: {:.3}s", elapsed.as_secs_f64());
                    println!("  Rate: {:.0} primes/sec", count as f64 / elapsed.as_secs_f64());
                    return;
                }
            }
            None => break,
        }
    }

    let elapsed = start.elapsed();
    let stats = processor.stats();
    println!("NO MOAT within norm {}", norm_bound);
    println!("  Primes processed: {}", stats.primes_processed);
    println!("  Origin max norm: {} (distance ~{:.0})", stats.max_norm_in_origin, (stats.max_norm_in_origin as f64).sqrt());
    println!("  Band size: {}", stats.band_size);
    println!("  Time: {:.3}s", elapsed.as_secs_f64());
    println!("  Rate: {:.0} primes/sec", count as f64 / elapsed.as_secs_f64());
}
