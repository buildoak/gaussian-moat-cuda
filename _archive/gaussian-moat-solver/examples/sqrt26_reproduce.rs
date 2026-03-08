use gaussian_moat_solver::connectivity::fullplane_band::FullPlaneBandProcessor;
use gaussian_moat_solver::sieve::prime_stream::SegmentedPrimeStream;
use std::time::Instant;

/// V2 validation: sqrt(26) reproduction
/// Expected: component size = 14,542,615,005, farthest = 943,460 + 376,039i
/// Expected norm bound: 1.03e12
fn main() {
    let k_squared = 26u64;
    let norm_bound = 1_030_000_000_000u64; // 1.03e12

    eprintln!(
        "V2 Validation: sqrt({}) - Tsuchimura reproduction",
        k_squared
    );
    eprintln!("k = {:.4}", (k_squared as f64).sqrt());
    eprintln!("Norm bound: {}", norm_bound);
    eprintln!("Expected component size: 14,542,615,005");
    eprintln!("Expected farthest: 943,460 + 376,039i (norm ~1,015,638^2)");
    eprintln!();

    let start = Instant::now();
    let mut stream = SegmentedPrimeStream::new(norm_bound, k_squared);
    let mut processor = FullPlaneBandProcessor::new_lower_bound(k_squared);

    let mut count = 0u64;
    let mut last_norm = 0u64;

    loop {
        match stream.next() {
            Some(prime) => {
                debug_assert!(prime.norm >= last_norm, "Norm order violation");
                last_norm = prime.norm;
                count += 1;

                if let Some(result) = processor.process_prime(&prime) {
                    let elapsed = start.elapsed();
                    println!("MOAT FOUND!");
                    println!("  k^2 = {}", k_squared);
                    println!(
                        "  Max norm in origin component: {}",
                        result.max_norm_reached
                    );
                    println!("  Max distance reached: {:.1}", result.max_distance_reached);
                    println!("  Total primes processed: {}", result.total_primes);
                    println!(
                        "  Time: {:.3}s ({:.1} min)",
                        elapsed.as_secs_f64(),
                        elapsed.as_secs_f64() / 60.0
                    );
                    println!(
                        "  Rate: {:.0} primes/sec",
                        count as f64 / elapsed.as_secs_f64()
                    );

                    let stats = processor.stats();
                    println!("  Final band size: {}", stats.band_size);
                    return;
                }
            }
            None => break,
        }
    }

    let elapsed = start.elapsed();
    let stats = processor.stats();
    println!("NO MOAT FOUND within norm bound {}", norm_bound);
    println!("  Primes processed: {}", stats.primes_processed);
    println!("  Origin component max norm: {}", stats.max_norm_in_origin);
    println!("  Band size at end: {}", stats.band_size);
    println!(
        "  Time: {:.3}s ({:.1} min)",
        elapsed.as_secs_f64(),
        elapsed.as_secs_f64() / 60.0
    );
}
