//! Benchmark sieve throughput at high norm bands to measure bucket sieve improvement.
//! Usage: cargo run --release --example bench_high_norm_band

use gaussian_moat_solver::sieve::prime_stream::SegmentedPrimeStream;
use std::time::Instant;

fn bench_band(start_norm: u64, band_width: u64, label: &str) {
    let norm_bound = start_norm + band_width;
    eprintln!("--- {} : [{:.2e}, {:.2e}] ---", label, start_norm as f64, norm_bound as f64);

    let start = Instant::now();
    let mut stream = SegmentedPrimeStream::new_with_start(start_norm, norm_bound, 36);
    let init_time = start.elapsed().as_secs_f64();
    eprintln!("  Init (base prime sieve): {:.3}s", init_time);

    let gen_start = Instant::now();
    let mut count: u64 = 0;
    while stream.next().is_some() {
        count += 1;
    }
    let gen_time = gen_start.elapsed().as_secs_f64();
    let total_time = start.elapsed().as_secs_f64();

    println!(
        "{}: {} primes in {:.3}s (init={:.3}s gen={:.3}s) = {:.0} primes/sec",
        label, count, total_time, init_time, gen_time,
        if gen_time > 0.0 { count as f64 / gen_time } else { 0.0 }
    );
}

fn main() {
    // Band at norm 1e9 (small base primes, should be fast)
    bench_band(1_000_000_000, 100_000_000, "1e9+1e8");

    // Band at norm 1e12 (medium base primes)
    bench_band(1_000_000_000_000, 100_000_000, "1e12+1e8");

    // Band at norm 1e14 (large base primes — simulates sqrt(36) conditions)
    bench_band(100_000_000_000_000, 100_000_000, "1e14+1e8");

    // Band at norm 1e15 (closer to sqrt(36) conditions)
    bench_band(1_000_000_000_000_000, 100_000_000, "1e15+1e8");

    // Band at norm 6.4e15 (actual sqrt(36) scale)
    bench_band(6_400_000_000_000_000, 100_000_000, "6.4e15+1e8");
}
