use serde::{Deserialize, Serialize};

/// A Gaussian integer a + bi where a, b are integers.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
pub struct GaussianInt {
    pub re: i64,
    pub im: i64,
}

impl GaussianInt {
    /// Creates a new Gaussian integer.
    pub const fn new(re: i64, im: i64) -> Self {
        Self { re, im }
    }

    /// Norm: re^2 + im^2
    pub fn norm(&self) -> u64 {
        (self.re * self.re + self.im * self.im) as u64
    }

    /// Check if this Gaussian integer is a Gaussian prime.
    pub fn is_prime(&self) -> bool {
        let a = self.re.unsigned_abs();
        let b = self.im.unsigned_abs();

        // Zero is not prime
        if a == 0 && b == 0 {
            return false;
        }

        // If one component is zero (on an axis)
        if b == 0 {
            // Units: |a| = 1
            if a == 1 {
                return false;
            }
            // a must be a rational prime AND a ≡ 3 (mod 4)
            return is_rational_prime(a) && a % 4 == 3;
        }
        if a == 0 {
            if b == 1 {
                return false;
            }
            return is_rational_prime(b) && b % 4 == 3;
        }

        // Both components nonzero: norm must be a rational prime
        let n = a * a + b * b;
        is_rational_prime(n)
    }

    /// Conjugate: re - im*i
    pub fn conjugate(&self) -> Self {
        Self::new(self.re, -self.im)
    }

    /// Multiply: (a+bi)(c+di) = (ac-bd) + (ad+bc)i
    pub fn multiply(&self, other: &Self) -> Self {
        Self::new(
            self.re * other.re - self.im * other.im,
            self.re * other.im + self.im * other.re,
        )
    }

    /// Add two Gaussian integers.
    pub fn add(&self, other: &Self) -> Self {
        Self::new(self.re + other.re, self.im + other.im)
    }
}

/// Convenience: check if (a, b) is a Gaussian prime.
pub fn is_gaussian_prime(z: GaussianInt) -> bool {
    z.is_prime()
}

/// Trial division primality test (sufficient for norms up to ~10^14).
fn is_rational_prime(n: u64) -> bool {
    if n < 2 {
        return false;
    }
    if n < 4 {
        return true;
    }
    if n.is_multiple_of(2) || n.is_multiple_of(3) {
        return false;
    }
    let mut i = 5u64;
    while i * i <= n {
        if n.is_multiple_of(i) || n.is_multiple_of(i + 2) {
            return false;
        }
        i += 6;
    }
    true
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_norm() {
        assert_eq!(GaussianInt::new(3, 4).norm(), 25);
        assert_eq!(GaussianInt::new(0, 0).norm(), 0);
        assert_eq!(GaussianInt::new(1, 1).norm(), 2);
    }

    #[test]
    fn test_multiply() {
        // (2+i)(2-i) = 4 - i^2 = 4 + 1 = 5
        let a = GaussianInt::new(2, 1);
        let b = GaussianInt::new(2, -1);
        assert_eq!(a.multiply(&b), GaussianInt::new(5, 0));
    }

    #[test]
    fn test_conjugate() {
        let z = GaussianInt::new(3, 4);
        assert_eq!(z.conjugate(), GaussianInt::new(3, -4));
    }

    #[test]
    fn test_gaussian_prime_cases() {
        // 1+i is prime (norm 2, which is prime)
        assert!(GaussianInt::new(1, 1).is_prime());
        // 1-i is prime
        assert!(GaussianInt::new(1, -1).is_prime());

        // Units are NOT prime
        assert!(!GaussianInt::new(1, 0).is_prime());
        assert!(!GaussianInt::new(-1, 0).is_prime());
        assert!(!GaussianInt::new(0, 1).is_prime());
        assert!(!GaussianInt::new(0, -1).is_prime());

        // Zero is NOT prime
        assert!(!GaussianInt::new(0, 0).is_prime());

        // 3 ≡ 3 mod 4 -> stays prime
        assert!(GaussianInt::new(3, 0).is_prime());
        assert!(GaussianInt::new(-3, 0).is_prime());
        assert!(GaussianInt::new(0, 3).is_prime());

        // 7 ≡ 3 mod 4 -> stays prime
        assert!(GaussianInt::new(7, 0).is_prime());
        assert!(GaussianInt::new(0, 7).is_prime());

        // 2 is NOT a Gaussian prime on axis (2 ≡ 2 mod 4)
        assert!(!GaussianInt::new(2, 0).is_prime());

        // 5 ≡ 1 mod 4 -> splits, NOT prime on axis
        assert!(!GaussianInt::new(5, 0).is_prime());

        // 2+i: norm=5 (prime) -> Gaussian prime
        assert!(GaussianInt::new(2, 1).is_prime());
        assert!(GaussianInt::new(1, 2).is_prime());

        // 2+3i: norm=13 (prime) -> Gaussian prime
        assert!(GaussianInt::new(2, 3).is_prime());
        assert!(GaussianInt::new(3, 2).is_prime());

        // 4+i: norm=17 (prime) -> Gaussian prime
        assert!(GaussianInt::new(4, 1).is_prime());

        // 2+2i: norm=8 (not prime) -> NOT Gaussian prime
        assert!(!GaussianInt::new(2, 2).is_prime());

        // 11 ≡ 3 mod 4 -> stays prime
        assert!(GaussianInt::new(11, 0).is_prime());
        assert!(GaussianInt::new(0, 11).is_prime());

        // 13 ≡ 1 mod 4 -> splits, NOT prime on axis
        assert!(!GaussianInt::new(13, 0).is_prime());
    }

    #[test]
    fn test_rational_prime() {
        assert!(!is_rational_prime(0));
        assert!(!is_rational_prime(1));
        assert!(is_rational_prime(2));
        assert!(is_rational_prime(3));
        assert!(!is_rational_prime(4));
        assert!(is_rational_prime(5));
        assert!(is_rational_prime(7));
        assert!(!is_rational_prime(9));
        assert!(is_rational_prime(11));
        assert!(is_rational_prime(13));
        assert!(is_rational_prime(97));
        assert!(!is_rational_prime(100));
    }
}
