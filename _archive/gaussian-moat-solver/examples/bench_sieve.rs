use gaussian_moat_solver::sieve::prime_stream::SegmentedPrimeStream;
use std::time::Instant;

fn main() {
    let norm_bound = 100_000_000u64; // 1e8
    let k_squared = 36u64;

    let start = Instant::now();
    let mut stream = SegmentedPrimeStream::new(norm_bound, k_squared);
    let mut count = 0u64;
    let mut last_norm = 0u64;

    while let Some(p) = stream.next() {
        assert!(
            p.norm >= last_norm,
            "Norm order violated: {} < {}",
            p.norm,
            last_norm
        );
        last_norm = p.norm;
        count += 1;
    }

    let elapsed = start.elapsed();
    println!(
        "Generated {} Gaussian primes to norm {} in {:.3}s",
        count,
        norm_bound,
        elapsed.as_secs_f64()
    );
    println!(
        "Rate: {:.0} primes/sec",
        count as f64 / elapsed.as_secs_f64()
    );
}
