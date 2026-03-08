//! Test base prime sieve initialization cost at different scales.
//! The segmented sieve needs base primes up to sqrt(norm_bound).
//! At norm 6.4e15, sqrt(norm_bound) = 80M.

use std::time::Instant;

fn simple_sieve(limit: u64) -> Vec<u64> {
    if limit < 2 {
        return Vec::new();
    }
    let n = limit as usize;
    let mut composite = vec![false; n + 1];
    composite[0] = true;
    composite[1] = true;
    let mut p = 2usize;
    while (p as u128) * (p as u128) <= limit as u128 {
        if !composite[p] {
            let mut m = p * p;
            while m <= n {
                composite[m] = true;
                m += p;
            }
        }
        p += 1;
    }
    let mut primes = Vec::new();
    for (v, &is_composite) in composite.iter().enumerate().skip(2) {
        if !is_composite {
            primes.push(v as u64);
        }
    }
    primes
}

fn main() {
    let limits = [
        1_000u64,
        10_000,
        100_000,
        1_000_000,
        10_000_000,
        80_000_000, // sqrt(6.4e15)
        100_000_000,
    ];

    for &limit in &limits {
        let start = Instant::now();
        let primes = simple_sieve(limit);
        let elapsed = start.elapsed().as_secs_f64();
        println!(
            "simple_sieve({:.0e}) -> {} primes, {:.4}s, memory ~{:.1}MB",
            limit as f64,
            primes.len(),
            elapsed,
            limit as f64 / 1e6
        );
    }
}
