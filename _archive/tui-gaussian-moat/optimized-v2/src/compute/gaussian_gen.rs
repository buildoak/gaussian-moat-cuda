use super::bitmap::OctantBitmap;

/// Tonelli-Shanks algorithm: find r such that r^2 ≡ n (mod p).
/// Assumes p is an odd prime and n is a quadratic residue mod p.
/// Uses u128 intermediates to avoid overflow.
pub fn tonelli_shanks(n: u64, p: u64) -> u64 {
    // Special case: p ≡ 3 mod 4
    if p % 4 == 3 {
        return mod_pow(n, (p + 1) / 4, p);
    }

    // Factor out powers of 2: p - 1 = q * 2^s
    let mut q = p - 1;
    let mut s: u32 = 0;
    while q.is_multiple_of(2) {
        q /= 2;
        s += 1;
    }

    // Find a quadratic non-residue z
    let mut z = 2u64;
    while mod_pow(z, (p - 1) / 2, p) != p - 1 {
        z += 1;
    }

    let mut m = s;
    let mut c = mod_pow(z, q, p);
    let mut t = mod_pow(n, q, p);
    let mut r = mod_pow(n, q.div_ceil(2), p);

    loop {
        if t == 0 {
            return 0;
        }
        if t == 1 {
            return r;
        }

        // Find the least i such that t^(2^i) ≡ 1 mod p
        let mut i = 0u32;
        let mut tmp = t;
        while tmp != 1 {
            tmp = mod_mul(tmp, tmp, p);
            i += 1;
        }

        // Update
        let b = mod_pow(c, 1u64 << (m - i - 1), p);
        m = i;
        c = mod_mul(b, b, p);
        t = mod_mul(t, c, p);
        r = mod_mul(r, b, p);
    }
}

/// Modular multiplication using u128 to avoid overflow.
#[inline]
pub fn mod_mul(a: u64, b: u64, m: u64) -> u64 {
    ((a as u128 * b as u128) % m as u128) as u64
}

/// Modular exponentiation: base^exp mod m, using u128 intermediates.
pub fn mod_pow(mut base: u64, mut exp: u64, m: u64) -> u64 {
    if m == 1 {
        return 0;
    }
    let mut result = 1u64;
    base %= m;
    while exp > 0 {
        if exp % 2 == 1 {
            result = mod_mul(result, base, m);
        }
        exp /= 2;
        base = mod_mul(base, base, m);
    }
    result
}

/// Cornacchia's algorithm: find (a, b) such that a^2 + b^2 = p
/// for a prime p ≡ 1 (mod 4). Returns (a, b) with a >= b.
///
/// Steps:
/// 1. Find r = sqrt(-1) mod p using Tonelli-Shanks
/// 2. Euclidean descent until remainder < sqrt(p)
/// 3. Verify a^2 + b^2 = p
pub fn cornacchia(p: u64) -> (u64, u64) {
    assert!(p % 4 == 1, "cornacchia requires p ≡ 1 mod 4, got p={p}");
    assert!(p > 2, "cornacchia requires p > 2");

    // Step 1: Find sqrt(-1) mod p
    // We need r such that r^2 ≡ -1 ≡ p - 1 (mod p)
    let r = tonelli_shanks(p - 1, p);

    // Ensure r > p/2 (take the larger root if needed)
    let r = if r > p / 2 { r } else { p - r };

    // Step 2: Euclidean descent
    let limit = (p as f64).sqrt() as u64;
    let mut r0 = p;
    let mut r1 = r;
    while r1 > limit {
        let temp = r0 % r1;
        r0 = r1;
        r1 = temp;
    }

    let a = r1;
    // Use u128 to avoid overflow in verification
    let b_sq = p as u128 - (a as u128 * a as u128);
    let b = (b_sq as f64).sqrt() as u64;

    // Verify
    assert_eq!(
        a as u128 * a as u128 + b as u128 * b as u128,
        p as u128,
        "cornacchia failed: {a}^2 + {b}^2 != {p}"
    );

    if a >= b {
        (a, b)
    } else {
        (b, a)
    }
}

/// Generate all Gaussian primes with norm <= norm_bound and store in OctantBitmap.
///
/// Classification of rational primes:
/// - p = 2 (ramified): 2 = -i(1+i)^2, generates Gaussian prime (1, 1)
/// - p ≡ 1 mod 4 (split): p = a^2 + b^2 via Cornacchia, generates (a, b)
///   In the octant with a >= b, this single entry represents both a+bi and b+ai
///   via the D4 symmetry canonicalization in OctantBitmap::is_prime().
/// - p ≡ 3 mod 4 (inert): p stays prime as (p, 0)
pub fn generate_gaussian_primes(primes: &[u64], norm_bound: u64) -> OctantBitmap {
    let radius = (norm_bound as f64).sqrt() as u64 + 1;
    let mut bitmap = OctantBitmap::new(radius);

    for &p in primes {
        if p > norm_bound {
            break;
        }
        if p == 2 {
            // Ramified: 2 = -i(1+i)^2, the Gaussian prime is 1+i
            bitmap.set(1, 1);
        } else if p % 4 == 1 {
            // Split: p = a^2 + b^2
            let (a, b) = cornacchia(p);
            bitmap.set(a, b);
            // a+bi and b+ai are DIFFERENT Gaussian primes.
            // Under D4 symmetry, b+ai canonicalizes to (a, b) since a > b (swap).
            // So bitmap.set(a, b) alone is sufficient.
            // HOWEVER: if both (a,b) and (b,a) should be found via is_prime(),
            // we need is_prime(b, a) to work. Since is_prime swaps to (max,min),
            // is_prime(b, a) -> (a, b) -> found. Correct.
            //
            // But wait: there are TWO distinct Gaussian primes from p = a^2 + b^2:
            // namely a+bi and b+ai (when a != b). Under D4, both map to (a,b).
            // The bitmap stores ONE entry that represents BOTH via symmetry.
            // This is correct for moat BFS since the moat problem has D4 symmetry.
        } else {
            // Inert: p ≡ 3 mod 4, stays prime on real axis
            // p as a Gaussian integer is (p, 0), which is prime
            bitmap.set(p, 0);
        }
    }

    bitmap
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_mod_pow() {
        assert_eq!(mod_pow(2, 10, 1000), 24); // 1024 mod 1000
        assert_eq!(mod_pow(3, 0, 7), 1);
        assert_eq!(mod_pow(0, 5, 7), 0);
    }

    #[test]
    fn test_tonelli_shanks() {
        // 2^2 = 4 ≡ 4 mod 5
        let r = tonelli_shanks(4, 5);
        assert!(r == 2 || r == 3); // sqrt(4) mod 5 is 2 or 3
        assert_eq!(mod_mul(r, r, 5), 4);

        // For p=13: sqrt(-1) mod 13 = sqrt(12) mod 13
        let r = tonelli_shanks(12, 13);
        assert_eq!(mod_mul(r, r, 13), 12);
    }

    #[test]
    fn test_cornacchia_small() {
        assert_eq!(cornacchia(5), (2, 1)); // 5 = 4 + 1
        assert_eq!(cornacchia(13), (3, 2)); // 13 = 9 + 4
        assert_eq!(cornacchia(17), (4, 1)); // 17 = 16 + 1
        assert_eq!(cornacchia(29), (5, 2)); // 29 = 25 + 4
        assert_eq!(cornacchia(37), (6, 1)); // 37 = 36 + 1
        assert_eq!(cornacchia(41), (5, 4)); // 41 = 25 + 16
        assert_eq!(cornacchia(53), (7, 2)); // 53 = 49 + 4
        assert_eq!(cornacchia(61), (6, 5)); // 61 = 36 + 25
        assert_eq!(cornacchia(89), (8, 5)); // 89 = 64 + 25
        assert_eq!(cornacchia(97), (9, 4)); // 97 = 81 + 16
    }

    #[test]
    fn test_cornacchia_large() {
        // 1000000009 is prime and 1 mod 4.
        let (a, b) = cornacchia(1_000_000_009);
        assert_eq!(a as u128 * a as u128 + b as u128 * b as u128, 1_000_000_009);
    }

    #[test]
    fn test_generate_basic() {
        let primes: Vec<u64> = vec![2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37, 41, 43, 47];
        let bitmap = generate_gaussian_primes(&primes, 50);

        // From p=2: (1,1)
        assert!(bitmap.is_prime(1, 1));
        // From p=5=4+1: (2,1)
        assert!(bitmap.is_prime(2, 1));
        assert!(bitmap.is_prime(1, 2));
        // From p=13=9+4: (3,2)
        assert!(bitmap.is_prime(3, 2));
        assert!(bitmap.is_prime(2, 3));
        // From p=17=16+1: (4,1)
        assert!(bitmap.is_prime(4, 1));
        // Inert: 3, 7, 11, 19, 23, 31, 43, 47 on axes
        assert!(bitmap.is_prime(3, 0));
        assert!(bitmap.is_prime(7, 0));
        assert!(bitmap.is_prime(0, 3));
        assert!(bitmap.is_prime(0, 7));
        // Non-primes
        assert!(!bitmap.is_prime(2, 2));
        assert!(!bitmap.is_prime(4, 0)); // 4 not prime
    }

    #[test]
    fn test_count_all_quadrants_norm_100() {
        // Need all primes up to 100 for norm bound 100
        let small_primes: Vec<u64> = vec![
            2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37, 41, 43, 47, 53, 59, 61, 67, 71, 73, 79, 83,
            89, 97,
        ];
        let bitmap = generate_gaussian_primes(&small_primes, 100);
        assert_eq!(
            bitmap.count_all_quadrants(100),
            100,
            "norm <= 100 should give 100 Gaussian primes in all quadrants"
        );
    }

    #[test]
    fn test_count_all_quadrants_norm_10() {
        let small_primes: Vec<u64> = vec![2, 3, 5, 7];
        let bitmap = generate_gaussian_primes(&small_primes, 10);
        assert_eq!(
            bitmap.count_all_quadrants(10),
            16,
            "norm <= 10 should give 16 Gaussian primes"
        );
    }
}
