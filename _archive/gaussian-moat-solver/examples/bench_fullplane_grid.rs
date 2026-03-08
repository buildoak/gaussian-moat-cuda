//! Benchmark the FullPlaneBandProcessor with grid-based spatial index at high norm.
//!
//! Tests:
//! 1. Throughput at norm ~1e12 with k^2=26 (1M primes, band should stabilize)
//! 2. Throughput at norm ~1e12 with k^2=36 (larger band, more offsets)
//! 3. Band size stabilization check (logs every 100K primes)
//!
//! Usage: cargo run --release --example bench_fullplane_grid

use gaussian_moat_solver::connectivity::fullplane_band::FullPlaneBandProcessor;
use gaussian_moat_solver::sieve::prime_stream::SegmentedPrimeStream;
use std::time::Instant;

fn bench_band_processor(k_squared: u64, start_norm: u64, num_primes: u64) {
    let distance = (start_norm as f64).sqrt() as u64;
    eprintln!(
        "\n=== k^2={} start_norm={:.2e} distance={} target_primes={}K ===",
        k_squared,
        start_norm as f64,
        distance,
        num_primes / 1000
    );

    // Use upper-bound mode with virtual interior at distance
    let mut processor = FullPlaneBandProcessor::new(k_squared, distance);

    let k = (k_squared as f64).sqrt();
    let safe_start = distance.saturating_sub(k.ceil() as u64 + 1);
    let norm_start = safe_start * safe_start;
    let norm_end = u64::MAX / 2; // large enough

    let mut stream = SegmentedPrimeStream::new_with_start(norm_start, norm_end, k_squared);

    let start = Instant::now();
    let mut count = 0u64;
    let mut last_band_size = 0usize;
    let mut band_sizes = Vec::new();

    loop {
        match stream.next() {
            Some(prime) => {
                count += 1;
                if let Some(result) = processor.process_prime(&prime) {
                    eprintln!(
                        "  Moat detected at count={}: max_dist={:.1}",
                        count, result.max_distance_reached
                    );
                    break;
                }

                if count % 100_000 == 0 {
                    let bs = processor.band_size();
                    let elapsed = start.elapsed().as_secs_f64();
                    let rate = count as f64 / elapsed;
                    eprintln!(
                        "  {:>6}K primes | band={:>10} | delta={:>+8} | {:.0} primes/s | {:.1}s",
                        count / 1000,
                        bs,
                        bs as i64 - last_band_size as i64,
                        rate,
                        elapsed
                    );
                    band_sizes.push(bs);
                    last_band_size = bs;
                }

                if count >= num_primes {
                    break;
                }
            }
            None => {
                eprintln!("  Stream exhausted at count={}", count);
                break;
            }
        }
    }

    let elapsed = start.elapsed().as_secs_f64();
    let stats = processor.stats();
    let rate = count as f64 / elapsed;

    println!(
        "k^2={} | {} primes in {:.2}s = {:.0} primes/sec | final_band={} | origin_max_norm={}",
        k_squared, count, elapsed, rate, stats.band_size, stats.max_norm_in_origin
    );

    // Check stabilization: band sizes should plateau (deltas near zero)
    if band_sizes.len() >= 4 {
        let last_4: Vec<usize> = band_sizes[band_sizes.len() - 4..].to_vec();
        let max_delta = last_4
            .windows(2)
            .map(|w| (w[1] as i64 - w[0] as i64).unsigned_abs())
            .max()
            .unwrap_or(0);
        let avg_size: usize = last_4.iter().sum::<usize>() / last_4.len();
        let drift_pct = if avg_size > 0 {
            max_delta as f64 / avg_size as f64 * 100.0
        } else {
            0.0
        };
        println!(
            "  Stabilization: last 4 band sizes = {:?}, max_delta = {}, drift = {:.1}%",
            last_4, max_delta, drift_pct
        );
        if drift_pct < 5.0 {
            println!("  PASS: Band size stabilized (drift < 5%)");
        } else {
            println!("  WARN: Band size may not be stable yet");
        }
    }
}

fn main() {
    // Test 1: k^2=26 at norm ~1e12, 1M primes
    bench_band_processor(26, 1_000_000_000_000, 1_000_000);

    // Test 2: k^2=36 at norm ~1e12, 1M primes (bigger band, more offsets)
    bench_band_processor(36, 1_000_000_000_000, 1_000_000);

    // Test 3: k^2=26 at norm ~1e14 (higher scale, 500K primes)
    bench_band_processor(26, 100_000_000_000_000, 500_000);
}
