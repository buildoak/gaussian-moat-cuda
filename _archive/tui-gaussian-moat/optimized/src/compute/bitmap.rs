use bitvec::prelude::*;
use serde::{Deserialize, Serialize};

/// Stores Gaussian primes in first octant (a >= b >= 0, a > 0) with triangular packing.
/// 8-fold symmetry (D4) means any query (x, y) maps to its canonical (a, b) representative.
#[derive(Clone, Serialize, Deserialize)]
pub struct OctantBitmap {
    bits: BitVec,
    radius: u64,
    capacity: usize,
}

impl OctantBitmap {
    /// Create bitmap for primes with coordinates up to radius.
    pub fn new(radius: u64) -> Self {
        // Triangular packing: for a in 0..=radius, b in 0..=a
        // Total entries = sum(a+1 for a in 0..=radius) = (radius+1)*(radius+2)/2
        let r = radius as usize;
        let capacity = (r + 1) * (r + 2) / 2;
        Self {
            bits: bitvec![0; capacity],
            radius,
            capacity,
        }
    }

    /// Index into triangular array: row a contains entries for b = 0..=a
    /// Index = a*(a+1)/2 + b
    #[inline]
    fn octant_index(a: u64, b: u64) -> usize {
        let a = a as usize;
        let b = b as usize;
        a * (a + 1) / 2 + b
    }

    /// Set a prime at position (a, b) where a >= b >= 0.
    pub fn set(&mut self, a: u64, b: u64) {
        debug_assert!(a >= b, "set() requires a >= b, got a={a}, b={b}");
        let idx = Self::octant_index(a, b);
        if idx < self.capacity {
            self.bits.set(idx, true);
        }
    }

    /// Clear a prime's bit (useful when reusing the bitmap for visited tracking).
    pub fn clear(&mut self, a: u64, b: u64) {
        debug_assert!(a >= b, "clear() requires a >= b, got a={a}, b={b}");
        let idx = Self::octant_index(a, b);
        if idx < self.capacity {
            self.bits.set(idx, false);
        }
    }

    /// Clear bit for any (x, y) using D4 canonicalization.
    pub fn clear_canonical(&mut self, x: i64, y: i64) {
        let (mut a, mut b) = (x.unsigned_abs(), y.unsigned_abs());
        if a < b {
            std::mem::swap(&mut a, &mut b);
        }
        if a == 0 || a > self.radius {
            return;
        }
        self.clear(a, b);
    }

    /// Check if (x, y) is a Gaussian prime using 8-fold symmetry canonicalization.
    pub fn is_prime(&self, x: i64, y: i64) -> bool {
        let (mut a, mut b) = (x.unsigned_abs(), y.unsigned_abs());
        if a < b {
            std::mem::swap(&mut a, &mut b);
        }
        // After swap: a >= b >= 0
        if a == 0 {
            return false; // (0,0) is not prime
        }
        // Check bounds
        if a > self.radius {
            return false;
        }
        let idx = Self::octant_index(a, b);
        idx < self.capacity && self.bits[idx]
    }

    /// Count total primes stored.
    pub fn count(&self) -> usize {
        self.bits.count_ones()
    }

    /// Get the radius.
    pub fn radius(&self) -> u64 {
        self.radius
    }

    /// Count all Gaussian primes in ALL quadrants/octants (for comparison with
    /// brute-force counters that enumerate all (a,b) in [-R, R]^2).
    /// Each first-octant prime (a, b) with a > b > 0 represents 8 points.
    /// A prime (a, 0) on the real axis with a > 0 represents 4 points.
    /// A prime (a, a) on the diagonal with a > 0 represents 4 points.
    pub fn count_all_quadrants(&self, norm_bound: u64) -> usize {
        let mut total = 0usize;
        let r = self.radius as usize;
        for a in 1..=r {
            for b in 0..=a {
                let norm = (a * a + b * b) as u64;
                if norm > norm_bound {
                    break; // b only increases norm from here
                }
                let idx = Self::octant_index(a as u64, b as u64);
                if idx < self.capacity && self.bits[idx] {
                    if b == 0 {
                        total += 4; // (a,0), (-a,0), (0,a), (0,-a)
                    } else if a == b {
                        total += 4; // (a,a), (a,-a), (-a,a), (-a,-a)
                    } else {
                        total += 8; // all 8 D4 images
                    }
                }
            }
        }
        total
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_octant_index() {
        assert_eq!(OctantBitmap::octant_index(0, 0), 0);
        assert_eq!(OctantBitmap::octant_index(1, 0), 1);
        assert_eq!(OctantBitmap::octant_index(1, 1), 2);
        assert_eq!(OctantBitmap::octant_index(2, 0), 3);
        assert_eq!(OctantBitmap::octant_index(2, 1), 4);
        assert_eq!(OctantBitmap::octant_index(2, 2), 5);
    }

    #[test]
    fn test_set_and_query() {
        let mut bm = OctantBitmap::new(10);
        bm.set(2, 1);
        assert!(bm.is_prime(2, 1));
        assert!(bm.is_prime(1, 2)); // swap symmetry
        assert!(bm.is_prime(-2, 1)); // sign symmetry
        assert!(bm.is_prime(-2, -1)); // both signs
        assert!(bm.is_prime(2, -1));
        assert!(bm.is_prime(1, -2));
        assert!(bm.is_prime(-1, 2));
        assert!(bm.is_prime(-1, -2));
        assert!(!bm.is_prime(3, 1)); // not set
    }

    #[test]
    fn test_axis_prime() {
        let mut bm = OctantBitmap::new(10);
        bm.set(3, 0);
        assert!(bm.is_prime(3, 0));
        assert!(bm.is_prime(-3, 0));
        assert!(bm.is_prime(0, 3)); // D4 symmetry: swap axes
        assert!(bm.is_prime(0, -3));
    }

    #[test]
    fn test_clear() {
        let mut bm = OctantBitmap::new(10);
        bm.set(5, 2);
        assert!(bm.is_prime(5, 2));
        bm.clear(5, 2);
        assert!(!bm.is_prime(5, 2));
    }

    #[test]
    fn test_clear_canonical() {
        let mut bm = OctantBitmap::new(10);
        bm.set(4, 1);
        assert!(bm.is_prime(-1, 4));
        bm.clear_canonical(-1, 4);
        assert!(!bm.is_prime(4, 1));
        assert!(!bm.is_prime(-1, 4));
    }

    #[test]
    fn test_diagonal_prime() {
        let mut bm = OctantBitmap::new(10);
        bm.set(1, 1);
        assert!(bm.is_prime(1, 1));
        assert!(bm.is_prime(-1, 1));
        assert!(bm.is_prime(1, -1));
        assert!(bm.is_prime(-1, -1));
    }

    #[test]
    fn test_origin_not_prime() {
        let bm = OctantBitmap::new(10);
        assert!(!bm.is_prime(0, 0));
    }

    #[test]
    fn test_out_of_bounds() {
        let bm = OctantBitmap::new(5);
        assert!(!bm.is_prime(6, 0));
        assert!(!bm.is_prime(0, 6));
    }
}
