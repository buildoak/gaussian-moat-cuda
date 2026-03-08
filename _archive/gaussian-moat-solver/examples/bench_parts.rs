use std::time::Instant;

fn simple_sieve(limit: u64) -> Vec<u64> {
    if limit < 2 { return Vec::new(); }
    let n = limit as usize;
    let mut composite = vec![false; n + 1];
    composite[0] = true;
    composite[1] = true;
    let mut p = 2usize;
    while (p as u128) * (p as u128) <= limit as u128 {
        if !composite[p] {
            let mut m = p * p;
            while m <= n { composite[m] = true; m += p; }
        }
        p += 1;
    }
    let mut primes = Vec::new();
    for (v, &c) in composite.iter().enumerate().skip(2) {
        if !c { primes.push(v as u64); }
    }
    primes
}

fn sieve_range(base_primes: &[u64], lo: u64, hi_exclusive: u64) -> Vec<u64> {
    if hi_exclusive <= lo || hi_exclusive <= 2 { return Vec::new(); }
    let seg_lo = lo.max(2);
    if seg_lo >= hi_exclusive { return Vec::new(); }
    let len = (hi_exclusive - seg_lo) as usize;
    let mut composite = vec![false; len];
    for &p in base_primes {
        let p_sq = (p as u128) * (p as u128);
        if p_sq > (hi_exclusive - 1) as u128 { break; }
        let first = if p_sq >= seg_lo as u128 { p_sq as u64 }
        else {
            let rem = seg_lo % p;
            if rem == 0 { seg_lo } else { seg_lo + (p - rem) }
        };
        let mut m = first;
        while m < hi_exclusive { composite[(m - seg_lo) as usize] = true; m += p; }
    }
    let mut primes = Vec::new();
    for (idx, &c) in composite.iter().enumerate() {
        if !c { primes.push(seg_lo + idx as u64); }
    }
    primes
}

fn isqrt(n: u64) -> u64 {
    let mut x = (n as f64).sqrt() as u64;
    while (x as u128 + 1) * (x as u128 + 1) <= n as u128 { x += 1; }
    while (x as u128) * (x as u128) > n as u128 { x -= 1; }
    x
}

fn main() {
    let norm_bound = 100_000_000u64; // 1e8
    let segment_span = 262_144u64;

    // 1. Time base prime computation
    let start = Instant::now();
    let base_primes = simple_sieve(isqrt(norm_bound));
    let t_base = start.elapsed().as_secs_f64();
    println!("Base primes: {} primes in {:.3}ms", base_primes.len(), t_base * 1000.0);

    // 2. Time segmented sieve for a few segments
    let start = Instant::now();
    let mut total_rational = 0usize;
    let mut lo = 0u64;
    let n_segments = 100;
    for _ in 0..n_segments {
        let hi = (lo + segment_span).min(norm_bound);
        let primes = sieve_range(&base_primes, lo, hi);
        total_rational += primes.len();
        lo = hi;
        if lo >= norm_bound { break; }
    }
    let t_sieve = start.elapsed().as_secs_f64();
    println!("Sieve {} segments: {} primes in {:.3}ms ({:.0} primes/ms)", 
        n_segments, total_rational, t_sieve * 1000.0, total_rational as f64 / (t_sieve * 1000.0));

    // 3. Time Cornacchia decomposition
    let start = Instant::now();
    let test_primes = sieve_range(&base_primes, 0, norm_bound.min(1_000_000));
    let split_primes: Vec<_> = test_primes.iter().filter(|&&p| p % 4 == 1).copied().collect();
    let mut decomposed = 0usize;
    for &p in &split_primes {
        if gaussian_moat_solver::math::cornacchia::cornacchia(p).is_some() {
            decomposed += 1;
        }
    }
    let t_cornacchia = start.elapsed().as_secs_f64();
    println!("Cornacchia: {} decomposed out of {} split primes in {:.3}ms ({:.0}/ms)", 
        decomposed, split_primes.len(), t_cornacchia * 1000.0, decomposed as f64 / (t_cornacchia * 1000.0));

    // 4. Time larger segment span
    let large_span = 4_000_000u64;
    let start = Instant::now();
    let mut total_large = 0usize;
    let mut lo = 0u64;
    let n_large = 25;
    for _ in 0..n_large {
        let hi = (lo + large_span).min(norm_bound);
        let primes = sieve_range(&base_primes, lo, hi);
        total_large += primes.len();
        lo = hi;
        if lo >= norm_bound { break; }
    }
    let t_large = start.elapsed().as_secs_f64();
    println!("Large segments (4M span, {} segments): {} primes in {:.3}ms ({:.0} primes/ms)", 
        n_large, total_large, t_large * 1000.0, total_large as f64 / (t_large * 1000.0));
}
