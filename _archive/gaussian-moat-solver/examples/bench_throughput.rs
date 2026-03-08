use gaussian_moat_solver::sieve::prime_stream::SegmentedPrimeStream;
use std::time::Instant;

fn main() {
    let k_squared = 26u64;

    for &norm_bound in &[100_000_000u64, 1_000_000_000u64] {
        eprintln!("--- norm_bound = {} ---", norm_bound);
        let start = Instant::now();
        let mut stream = SegmentedPrimeStream::new(norm_bound, k_squared);
        let mut count = 0u64;
        let mut last_report = Instant::now();
        while stream.next().is_some() {
            count += 1;
            if count % 1_000_000 == 0 && last_report.elapsed().as_secs() >= 2 {
                let elapsed = start.elapsed().as_secs_f64();
                eprintln!("  {:.1}M primes, {:.1}s, {:.0} primes/sec",
                    count as f64 / 1e6, elapsed, count as f64 / elapsed);
                last_report = Instant::now();
            }
        }
        let elapsed = start.elapsed().as_secs_f64();
        println!("norm_bound={}: {} primes in {:.3}s = {:.0} primes/sec",
            norm_bound, count, elapsed, count as f64 / elapsed);
    }
}
