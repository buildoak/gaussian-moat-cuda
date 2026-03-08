use gaussian_moat_solver::connectivity::band_processor::BandProcessor;
use gaussian_moat_solver::sieve::prime_stream::SegmentedPrimeStream;
use std::time::Instant;

fn main() {
    let k_squared = 26u64;
    let norm_bound = 100_000_000u64;
    
    // Pre-collect primes to isolate connectivity cost
    eprintln!("Collecting primes...");
    let mut stream = SegmentedPrimeStream::new(norm_bound, k_squared);
    let mut primes = Vec::new();
    while let Some(p) = stream.next() {
        primes.push(p);
    }
    eprintln!("Collected {} primes", primes.len());
    
    // Benchmark connectivity only
    let start = Instant::now();
    let mut processor = BandProcessor::new(k_squared);
    for prime in &primes {
        processor.process_prime(prime);
    }
    let elapsed = start.elapsed().as_secs_f64();
    println!("Connectivity only: {} primes in {:.3}s = {:.0} primes/sec", 
        primes.len(), elapsed, primes.len() as f64 / elapsed);
    println!("  Per prime: {:.0}ns", elapsed * 1e9 / primes.len() as f64);
    println!("  Per lookup (80 per prime): {:.0}ns", elapsed * 1e9 / (primes.len() as f64 * 80.0));
}
