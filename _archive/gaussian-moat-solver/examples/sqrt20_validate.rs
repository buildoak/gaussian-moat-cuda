use gaussian_moat_solver::connectivity::fullplane_band::FullPlaneBandProcessor;
use gaussian_moat_solver::sieve::prime_stream::SegmentedPrimeStream;
use std::time::Instant;

/// V1 validation: sqrt(20) at norm 1e8
/// Uses the full-plane band processor for correct associate handling.
fn main() {
    let k_squared = 20u64;
    let norm_bound = 100_000_000u64; // 1e8

    eprintln!(
        "V1 Validation: sqrt({}) at norm bound {}",
        k_squared, norm_bound
    );
    eprintln!("k = {:.4}", (k_squared as f64).sqrt());

    let start = Instant::now();
    let mut stream = SegmentedPrimeStream::new(norm_bound, k_squared);
    let mut processor = FullPlaneBandProcessor::new_lower_bound(k_squared);

    let mut count = 0u64;
    let mut last_norm = 0u64;

    loop {
        match stream.next() {
            Some(prime) => {
                assert!(
                    prime.norm >= last_norm,
                    "Norm order violation at prime #{}: {} < {}",
                    count,
                    prime.norm,
                    last_norm
                );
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
                    println!("  Time: {:.3}s", elapsed.as_secs_f64());
                    println!(
                        "  Rate: {:.0} primes/sec",
                        count as f64 / elapsed.as_secs_f64()
                    );
                    return;
                }

                if count % 1_000_000 == 0 {
                    let elapsed = start.elapsed();
                    let stats = processor.stats();
                    eprintln!(
                        "[{:.1}M primes] norm={} band={} origin_max={} reached={:.1} {:.1}s",
                        count as f64 / 1e6,
                        last_norm,
                        stats.band_size,
                        stats.max_norm_in_origin,
                        (stats.max_norm_in_origin as f64).sqrt(),
                        elapsed.as_secs_f64()
                    );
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
    println!("  Time: {:.3}s", elapsed.as_secs_f64());
}
