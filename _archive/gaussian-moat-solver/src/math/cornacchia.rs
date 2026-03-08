/// Tonelli-Shanks algorithm: find r such that r^2 ≡ n (mod p).
/// Assumes p is an odd prime and n is a quadratic residue mod p.
/// Uses u128 intermediates to avoid overflow.
/// Returns None if no square root exists.
pub fn tonelli_shanks(n: u64, p: u64) -> Option<u64> {
    // Special case: p ≡ 3 mod 4
    if p % 4 == 3 {
        return Some(mod_pow(n, (p + 1) / 4, p));
    }

    // Factor out powers of 2: p - 1 = q * 2^s
    let mut q = p - 1;
    let mut s: u32 = 0;
    while q % 2 == 0 {
        q /= 2;
        s += 1;
    }

    // Find a quadratic non-residue z
    let mut z = 2u64;
    while mod_pow(z, (p - 1) / 2, p) != p - 1 {
        z += 1;
        if z >= p {
            return None; // Safety check
        }
    }

    let mut m = s;
    let mut c = mod_pow(z, q, p);
    let mut t = mod_pow(n, q, p);
    let mut r = mod_pow(n, (q + 1) / 2, p);

    loop {
        if t == 0 {
            return Some(0);
        }
        if t == 1 {
            return Some(r);
        }

        // Find the least i such that t^(2^i) ≡ 1 mod p
        let mut i = 0u32;
        let mut tmp = t;
        while tmp != 1 {
            tmp = mod_mul(tmp, tmp, p);
            i += 1;
            if i >= m {
                return None; // No solution
            }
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
        if exp & 1 == 1 {
            result = mod_mul(result, base, m);
        }
        exp >>= 1;
        base = mod_mul(base, base, m);
    }
    result
}

/// Fast path to find r such that r^2 ≡ -1 (mod p) for odd prime p ≡ 1 (mod 4).
///
/// - If p ≡ 5 (mod 8), 2^((p-1)/4) is always a square root of -1 mod p.
/// - If p ≡ 1 (mod 8), try small bases z and look for z^((p-1)/4) whose square is -1.
pub fn fast_sqrt_neg1(p: u64) -> Option<u64> {
    if p <= 2 || p % 4 != 1 {
        return None;
    }

    let exp = (p - 1) >> 2;
    if p % 8 == 5 {
        return Some(mod_pow(2, exp, p));
    }

    let mut z = 3u64;
    while z < p {
        let r = mod_pow(z, exp, p);
        if mod_mul(r, r, p) == p - 1 {
            return Some(r);
        }
        z = if z == 3 { 5 } else { z + 1 };
    }

    None
}

/// Cornacchia's algorithm: find (a, b) such that a^2 + b^2 = p
/// for a prime p ≡ 1 (mod 4). Returns (a, b) with a >= b.
/// Returns None if decomposition fails.
///
/// Steps:
/// 1. Find r = sqrt(-1) mod p using fast_sqrt_neg1
/// 2. Euclidean descent until remainder < sqrt(p)
/// 3. Verify a^2 + b^2 = p
pub fn cornacchia(p: u64) -> Option<(u64, u64)> {
    if p % 4 != 1 {
        return None;
    }
    if p <= 2 {
        return None;
    }

    // Step 1: Find sqrt(-1) mod p
    // We need r such that r^2 ≡ -1 ≡ p - 1 (mod p)
    let r = fast_sqrt_neg1(p)?;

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
    if a as u128 * a as u128 + b as u128 * b as u128 != p as u128 {
        return None;
    }

    if a >= b {
        Some((a, b))
    } else {
        Some((b, a))
    }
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
        let r = tonelli_shanks(4, 5).unwrap();
        assert!(r == 2 || r == 3); // sqrt(4) mod 5 is 2 or 3
        assert_eq!(mod_mul(r, r, 5), 4);

        // For p=13: sqrt(-1) mod 13 = sqrt(12) mod 13
        let r = tonelli_shanks(12, 13).unwrap();
        assert_eq!(mod_mul(r, r, 13), 12);
    }

    #[test]
    fn test_tonelli_shanks_no_solution() {
        // 2 is not a quadratic residue mod 5 (2^((5-1)/2) = 4 ≡ -1 mod 5)
        assert_eq!(tonelli_shanks(2, 5), None);
    }

    #[test]
    fn test_fast_sqrt_neg1() {
        for &p in &[5u64, 13, 17, 29, 37, 41, 53, 61, 73, 89, 97] {
            let r = fast_sqrt_neg1(p).unwrap();
            assert_eq!(mod_mul(r, r, p), p - 1);
        }
    }

    #[test]
    fn test_cornacchia_small() {
        assert_eq!(cornacchia(5), Some((2, 1))); // 5 = 4 + 1
        assert_eq!(cornacchia(13), Some((3, 2))); // 13 = 9 + 4
        assert_eq!(cornacchia(17), Some((4, 1))); // 17 = 16 + 1
        assert_eq!(cornacchia(29), Some((5, 2))); // 29 = 25 + 4
        assert_eq!(cornacchia(37), Some((6, 1))); // 37 = 36 + 1
        assert_eq!(cornacchia(41), Some((5, 4))); // 41 = 25 + 16
        assert_eq!(cornacchia(53), Some((7, 2))); // 53 = 49 + 4
        assert_eq!(cornacchia(61), Some((6, 5))); // 61 = 36 + 25
        assert_eq!(cornacchia(89), Some((8, 5))); // 89 = 64 + 25
        assert_eq!(cornacchia(97), Some((9, 4))); // 97 = 81 + 16
    }

    #[test]
    fn test_cornacchia_invalid() {
        // Test p ≡ 3 mod 4
        assert_eq!(cornacchia(3), None);
        assert_eq!(cornacchia(7), None);
        assert_eq!(cornacchia(11), None);

        // Test p = 2
        assert_eq!(cornacchia(2), None);
    }

    #[test]
    fn test_cornacchia_large() {
        // 1000000009 is prime and 1 mod 4.
        let (a, b) = cornacchia(1_000_000_009).unwrap();
        assert_eq!(a as u128 * a as u128 + b as u128 * b as u128, 1_000_000_009);
    }

    #[test]
    fn test_mod_mul() {
        assert_eq!(mod_mul(123456789, 987654321, 1000000007), 259106859);
        assert_eq!(mod_mul(0, 123, 456), 0);
        assert_eq!(mod_mul(123, 0, 456), 0);
        assert_eq!(mod_mul(1, 123, 456), 123);
    }
}
