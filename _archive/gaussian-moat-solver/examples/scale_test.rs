//! Scale test: measure sieve throughput at increasing norm bounds.
//! Usage: cargo run --release --example scale_test -- <norm_bound>

use gaussian_moat_solver::sieve::prime_stream::SegmentedPrimeStream;
use std::time::Instant;

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let norm_bound: u64 = if args.len() > 1 {
        args[1].parse().expect("norm_bound must be a u64")
    } else {
        1_000_000_000 // default 1e9
    };

    eprintln!("Scale test: norm_bound = {:.2e} ({})", norm_bound as f64, norm_bound);

    let start = Instant::now();
    let mut stream = SegmentedPrimeStream::new(norm_bound, 36);
    let init_time = start.elapsed().as_secs_f64();
    eprintln!("  Stream init (base prime sieve): {:.3}s", init_time);

    let gen_start = Instant::now();
    let mut count: u64 = 0;
    let mut last_report = Instant::now();

    while let Some(_prime) = stream.next() {
        count += 1;
        if count % 10_000_000 == 0 && last_report.elapsed().as_secs_f64() > 5.0 {
            let elapsed = gen_start.elapsed().as_secs_f64();
            eprintln!(
                "  Progress: {:.1}M primes, {:.1}s, {:.0} primes/sec",
                count as f64 / 1e6,
                elapsed,
                count as f64 / elapsed
            );
            last_report = Instant::now();
        }
    }

    let total_time = gen_start.elapsed().as_secs_f64();
    let total_with_init = start.elapsed().as_secs_f64();

    println!(
        "norm_bound={:.2e} primes={} wall_time={:.3}s init_time={:.3}s gen_time={:.3}s primes_per_sec={:.0}",
        norm_bound as f64,
        count,
        total_with_init,
        init_time,
        total_time,
        if total_time > 0.0 { count as f64 / total_time } else { 0.0 }
    );
}
