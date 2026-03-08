use tui_gaussian_moat::math::GaussianInt;

/// Validate that our Gaussian prime classifier produces the correct count
/// of Gaussian primes for small norms. These reference counts are from
/// zebengberg's test suite (python/test_gaussianprimes.py):
///   norm 10: 16 total (all 4 quadrants + axes)
///   norm 100: 100
///   norm 1000: 668
///   norm 10000: 4928
fn count_gaussian_primes(norm_bound: u64) -> usize {
    let max_coord = (norm_bound as f64).sqrt() as i64 + 1;
    let mut count = 0usize;
    for a in -max_coord..=max_coord {
        for b in -max_coord..=max_coord {
            let n = (a * a + b * b) as u64;
            if n == 0 || n > norm_bound {
                continue;
            }
            if GaussianInt::new(a, b).is_prime() {
                count += 1;
            }
        }
    }
    count
}

#[test]
fn rust_prime_count_matches_known_values() {
    // From zebengberg's Python test suite
    assert_eq!(
        count_gaussian_primes(10),
        16,
        "norm <= 10 should give 16 Gaussian primes"
    );
    assert_eq!(
        count_gaussian_primes(100),
        100,
        "norm <= 100 should give 100 Gaussian primes"
    );
    assert_eq!(
        count_gaussian_primes(1000),
        668,
        "norm <= 1000 should give 668 Gaussian primes"
    );
}

#[test]
fn rust_prime_count_norm_10000() {
    assert_eq!(
        count_gaussian_primes(10000),
        4928,
        "norm <= 10000 should give 4928 Gaussian primes"
    );
}

/// Verify specific known Gaussian primes.
#[test]
fn specific_known_primes() {
    // 1+i (norm 2, ramified from p=2)
    assert!(GaussianInt::new(1, 1).is_prime());
    // 2+i (norm 5 = prime that splits)
    assert!(GaussianInt::new(2, 1).is_prime());
    // 1+2i
    assert!(GaussianInt::new(1, 2).is_prime());
    // 3+0i (3 ≡ 3 mod 4, stays prime)
    assert!(GaussianInt::new(3, 0).is_prime());
    // 7+0i (7 ≡ 3 mod 4)
    assert!(GaussianInt::new(7, 0).is_prime());
    // 2+3i (norm 13 = prime)
    assert!(GaussianInt::new(2, 3).is_prime());
    // 4+1i (norm 17 = prime)
    assert!(GaussianInt::new(4, 1).is_prime());
}

/// Verify specific known non-primes.
#[test]
fn specific_known_non_primes() {
    // 0 is not prime
    assert!(!GaussianInt::new(0, 0).is_prime());
    // Units
    assert!(!GaussianInt::new(1, 0).is_prime());
    assert!(!GaussianInt::new(-1, 0).is_prime());
    assert!(!GaussianInt::new(0, 1).is_prime());
    assert!(!GaussianInt::new(0, -1).is_prime());
    // 5 ≡ 1 mod 4 splits, not prime on axis
    assert!(!GaussianInt::new(5, 0).is_prime());
    // 2 is not ≡ 3 mod 4
    assert!(!GaussianInt::new(2, 0).is_prime());
    // (2,2) norm=8, not prime
    assert!(!GaussianInt::new(2, 2).is_prime());
    // (3,3) norm=18, not prime
    assert!(!GaussianInt::new(3, 3).is_prime());
}

/// First 1000 primes check: generate all Gaussian primes with norm <= 1000
/// in the first quadrant and verify the count matches Python output.
#[test]
fn first_quadrant_primes_match_python_count() {
    // Python prototype reports 173 first-quadrant primes (a>0, b>=0 OR a==0, b>0) at norm <= 1000
    // C++ (zebengberg) reports 167 (a>0 only, excludes imaginary axis)
    let max_coord = 32i64; // sqrt(1000) ≈ 31.6
    let mut first_quadrant_count = 0usize;
    let mut first_quadrant_no_axis = 0usize;
    for a in 0..=max_coord {
        for b in 0..=max_coord {
            let n = (a * a + b * b) as u64;
            if n == 0 || n > 1000 {
                continue;
            }
            if GaussianInt::new(a, b).is_prime() {
                if a > 0 || b > 0 {
                    first_quadrant_count += 1;
                }
                if a > 0 {
                    first_quadrant_no_axis += 1;
                }
            }
        }
    }
    assert_eq!(
        first_quadrant_count, 173,
        "first quadrant including imaginary axis"
    );
    assert_eq!(
        first_quadrant_no_axis, 167,
        "first quadrant excluding imaginary axis (C++ convention)"
    );
}
