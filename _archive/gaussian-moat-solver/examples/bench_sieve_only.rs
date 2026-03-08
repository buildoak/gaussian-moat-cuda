use gaussian_moat_solver::sieve::prime_stream::SegmentedPrimeStream;
use std::time::Instant;

fn main() {
    let norm_bound = 1_000_000_000u64; // 1e9

    eprintln!("Benchmarking sieve to norm {}", norm_bound);
    let start = Instant::now();
    let mut stream = SegmentedPrimeStream::new(norm_bound, 36);
    let mut count = 0u64;
    let mut last_norm = 0u64;

    while let Some(prime) = stream.next() {
        debug_assert!(prime.norm >= last_norm);
        last_norm = prime.norm;
        count += 1;
    }

    let elapsed = start.elapsed().as_secs_f64();
    println!("Primes to norm 1e9: {}", count);
    println!("Time: {:.3}s", elapsed);
    println!("Rate: {:.0} primes/sec", count as f64 / elapsed);
    println!("Rate: {:.1}M primes/sec", count as f64 / elapsed / 1e6);
}
