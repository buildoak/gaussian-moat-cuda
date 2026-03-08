use tui_gaussian_moat_optimized::compute::donut_block_sieve::DonutBlockSieve;
use tui_gaussian_moat_optimized::compute::segmented_sieve::StripSieve;

/// Compare DonutBlockSieve vs StripSieve strip-by-strip, bit-for-bit.
fn validate_at_norm(norm_bound: u64, strip_height: u64) {
    let strip_sieve = StripSieve::new(norm_bound, strip_height);
    let donut_block = DonutBlockSieve::new(norm_bound, strip_height);

    let mut strip_count = 0u64;
    let mut total_primes_strip = 0usize;
    let mut total_primes_block = 0usize;

    for (s, d) in strip_sieve.iter_strips().zip(donut_block.iter_strips()) {
        assert_eq!(
            s.b_start, d.b_start,
            "b_start mismatch at strip {strip_count}"
        );
        assert_eq!(s.b_end, d.b_end, "b_end mismatch at strip {strip_count}");
        assert_eq!(s.width, d.width, "width mismatch at strip {strip_count}");

        // Bit-for-bit comparison
        assert_eq!(
            s.primes.len(),
            d.primes.len(),
            "bitvec length mismatch at strip {strip_count}"
        );

        if s.primes != d.primes {
            // Find first differing position for diagnostic
            for i in 0..s.primes.len() {
                if s.primes[i] != d.primes[i] {
                    let row = i / s.width as usize;
                    let col = i % s.width as usize;
                    let b = s.b_start + row as u64;
                    let a = col as u64;
                    let norm = a * a + b * b;
                    panic!(
                        "Bit mismatch at strip {}, position ({}, {}), norm={}: StripSieve={}, DonutBlockSieve={}",
                        strip_count, a, b, norm, s.primes[i], d.primes[i]
                    );
                }
            }
        }

        total_primes_strip += s.count();
        total_primes_block += d.count();
        strip_count += 1;
    }

    assert_eq!(
        total_primes_strip, total_primes_block,
        "Total prime count mismatch at norm {norm_bound}"
    );

    eprintln!(
        "PASS: norm={norm_bound}, height={strip_height}, strips={strip_count}, primes={total_primes_strip}"
    );
}

#[test]
fn test_donut_block_matches_strip_norm_1e4() {
    validate_at_norm(10_000, 10);
}

#[test]
fn test_donut_block_matches_strip_norm_1e5() {
    validate_at_norm(100_000, 50);
}

#[test]
fn test_donut_block_matches_strip_norm_1e6() {
    validate_at_norm(1_000_000, 100);
}

#[test]
fn test_donut_block_matches_strip_different_heights() {
    for &height in &[5, 10, 20, 50, 100, 200] {
        validate_at_norm(10_000, height);
    }
}

#[test]
fn test_donut_block_matches_strip_norm_1e4_height_1() {
    // Edge case: strip height of 1 (each strip is a single row)
    validate_at_norm(10_000, 1);
}
