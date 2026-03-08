//! Measure the cost of sieving individual segments at different norm ranges.
//! This isolates the per-segment sieve cost which is the main bottleneck.

use gaussian_moat_solver::sieve::prime_stream::SegmentedPrimeStream;
use std::time::Instant;

fn main() {
    // Test: start a stream at a high norm and measure how fast it produces primes.
    // This simulates the upper-bound variant starting at distance D.

    let test_cases: Vec<(u64, u64, &str)> = vec![
        // (start_norm, end_norm, label)
        (0, 100_000_000, "norm 0 to 1e8"),
        (1_000_000_000, 1_100_000_000, "norm 1e9 to 1.1e9"),
        (10_000_000_000, 10_100_000_000, "norm 1e10 to 1.01e10"),
        (100_000_000_000, 100_100_000_000, "norm 1e11 to 1.001e11"),
        (1_000_000_000_000, 1_000_100_000_000, "norm 1e12 to 1.0001e12"),
        (10_000_000_000_000, 10_000_100_000_000, "norm 1e13 to 1.00001e13"),
        (100_000_000_000_000, 100_000_100_000_000, "norm 1e14 to 1.000001e14"),
    ];

    for (start_norm, end_norm, label) in &test_cases {
        eprintln!("Testing: {}", label);
        let start = Instant::now();
        let mut stream = SegmentedPrimeStream::new_with_start(*start_norm, *end_norm, 36);
        let init_time = start.elapsed().as_secs_f64();

        let gen_start = Instant::now();
        let mut count: u64 = 0;
        while let Some(_prime) = stream.next() {
            count += 1;
        }
        let gen_time = gen_start.elapsed().as_secs_f64();

        println!(
            "{}: primes={}, init={:.3}s, gen={:.3}s, primes/sec={:.0}, base_prime_sqrt={:.0}",
            label,
            count,
            init_time,
            gen_time,
            if gen_time > 0.001 { count as f64 / gen_time } else { 0.0 },
            (*end_norm as f64).sqrt()
        );
    }
}
