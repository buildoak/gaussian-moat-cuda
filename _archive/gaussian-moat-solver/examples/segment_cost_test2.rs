//! Measure segment cost at sqrt(36) scale norms (1e15, 6.4e15)

use gaussian_moat_solver::sieve::prime_stream::SegmentedPrimeStream;
use std::time::Instant;

fn main() {
    let test_cases: Vec<(u64, u64, &str)> = vec![
        (1_000_000_000_000_000, 1_000_000_100_000_000, "norm 1e15, 1e8 span"),
        (6_400_000_000_000_000, 6_400_000_100_000_000, "norm 6.4e15 (sqrt36 scale), 1e8 span"),
    ];

    for (start_norm, end_norm, label) in &test_cases {
        eprintln!("Testing: {}", label);
        let start = Instant::now();
        let mut stream = SegmentedPrimeStream::new_with_start(*start_norm, *end_norm, 36);
        let init_time = start.elapsed().as_secs_f64();
        eprintln!("  Init took {:.3}s (base primes up to sqrt({:.2e}) = {:.0})", init_time, *end_norm as f64, (*end_norm as f64).sqrt());

        let gen_start = Instant::now();
        let mut count: u64 = 0;
        let mut last_report = Instant::now();
        while let Some(_prime) = stream.next() {
            count += 1;
            if count % 1_000_000 == 0 && last_report.elapsed().as_secs_f64() > 5.0 {
                let elapsed = gen_start.elapsed().as_secs_f64();
                eprintln!("  Progress: {:.1}M primes, {:.1}s, {:.0} primes/sec", count as f64 / 1e6, elapsed, count as f64 / elapsed);
                last_report = Instant::now();
            }
        }
        let gen_time = gen_start.elapsed().as_secs_f64();

        println!(
            "{}: primes={}, init={:.3}s, gen={:.3}s, primes/sec={:.0}",
            label, count, init_time, gen_time,
            if gen_time > 0.001 { count as f64 / gen_time } else { 0.0 }
        );
    }
}
