use bitvec::prelude::*;

use super::gaussian_gen::cornacchia;
use super::rational_sieve::SegmentedSieve as RationalSegmentedSieve;

/// Sieve that generates Gaussian primes one strip at a time.
pub struct StripSieve {
    rational_primes: Vec<u64>,
    norm_bound: u64,
    radius: u64,
    strip_height: u64,
}

/// A horizontal strip of the first octant containing Gaussian primes.
///
/// The bitmap uses rectangular indexing:
/// - rows represent `b in [b_start, b_end)`
/// - columns represent `a in [0, radius]`
/// - index = `(b - b_start) * width + a`
///
/// Coordinates with `a < b` are outside the first octant and are never set.
pub struct Strip {
    pub b_start: u64,
    pub b_end: u64,
    pub width: u64,
    pub primes: BitVec,
}

impl Strip {
    /// Check if `(a, b)` is a Gaussian prime in this strip.
    pub fn is_prime(&self, a: u64, b: u64) -> bool {
        if b < self.b_start || b >= self.b_end {
            return false;
        }
        if a < b || a >= self.width {
            return false;
        }
        let idx = ((b - self.b_start) as usize) * (self.width as usize) + (a as usize);
        idx < self.primes.len() && self.primes[idx]
    }

    /// Set a prime at `(a, b)`.
    pub fn set_prime(&mut self, a: u64, b: u64) {
        debug_assert!(b >= self.b_start && b < self.b_end);
        debug_assert!(a >= b);
        debug_assert!(a < self.width);
        let idx = ((b - self.b_start) as usize) * (self.width as usize) + (a as usize);
        if idx < self.primes.len() {
            self.primes.set(idx, true);
        }
    }

    /// Count primes in this strip.
    pub fn count(&self) -> usize {
        self.primes.count_ones()
    }

    /// Iterate over all primes in this strip, yielding `(a, b)` pairs.
    pub fn iter_primes(&self) -> impl Iterator<Item = (u64, u64)> + '_ {
        let width = self.width as usize;
        let b_start = self.b_start;
        self.primes.iter_ones().map(move |idx| {
            let b = b_start + (idx / width) as u64;
            let a = (idx % width) as u64;
            (a, b)
        })
    }
}

impl StripSieve {
    pub fn new(norm_bound: u64, strip_height: u64) -> Self {
        assert!(strip_height > 0, "strip_height must be > 0");
        let radius = (norm_bound as f64).sqrt() as u64;
        let sieve = RationalSegmentedSieve::new();
        let rational_primes = sieve.sieve(norm_bound);

        Self {
            rational_primes,
            norm_bound,
            radius,
            strip_height,
        }
    }

    pub fn radius(&self) -> u64 {
        self.radius
    }

    pub fn norm_bound(&self) -> u64 {
        self.norm_bound
    }

    pub fn strip_height(&self) -> u64 {
        self.strip_height
    }

    /// Maximum `b` such that there exists `a >= b` with `a^2 + b^2 <= norm_bound`.
    pub fn max_b(&self) -> u64 {
        ((self.norm_bound as f64 / 2.0).sqrt()) as u64
    }

    /// Number of strips needed to cover `b = 0..=max_b`.
    pub fn strip_count(&self) -> u64 {
        let max_b = self.max_b();
        (max_b + self.strip_height) / self.strip_height
    }

    /// Generate a single strip starting at `b_start`.
    pub fn generate_strip(&self, b_start: u64) -> Strip {
        let max_b = self.max_b();
        let b_end = (b_start + self.strip_height).min(max_b + 1);
        let width = self.radius + 1;
        let rows = (b_end - b_start) as usize;
        let num_bits = rows * (width as usize);
        let primes = bitvec![0; num_bits];

        let mut strip = Strip {
            b_start,
            b_end,
            width,
            primes,
        };

        for &p in &self.rational_primes {
            if p > self.norm_bound {
                break;
            }

            if p == 2 {
                if b_start <= 1 && 1 < b_end {
                    strip.set_prime(1, 1);
                }
            } else if p % 4 == 3 {
                if b_start == 0 && p <= self.radius {
                    strip.set_prime(p, 0);
                }
            } else if p % 4 == 1 {
                let (a, b) = cornacchia(p);
                if b >= b_start && b < b_end && a <= self.radius {
                    strip.set_prime(a, b);
                }
            }
        }

        strip
    }

    /// Iterate over all strips from bottom to top.
    pub fn iter_strips(&self) -> StripIterator<'_> {
        StripIterator {
            sieve: self,
            current_b: 0,
        }
    }
}

pub struct StripIterator<'a> {
    sieve: &'a StripSieve,
    current_b: u64,
}

impl<'a> Iterator for StripIterator<'a> {
    type Item = Strip;

    fn next(&mut self) -> Option<Self::Item> {
        if self.current_b > self.sieve.max_b() {
            return None;
        }

        let strip = self.sieve.generate_strip(self.current_b);
        self.current_b += self.sieve.strip_height;
        Some(strip)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::compute::gaussian_gen::generate_gaussian_primes;
    use crate::compute::rational_sieve::SegmentedSieve;

    /// Cross-validate: total primes across all strips must equal OctantBitmap.count()
    #[test]
    fn test_strip_total_matches_octant_bitmap_norm_1e4() {
        let norm_bound = 10_000u64;
        let strip_sieve = StripSieve::new(norm_bound, 10);

        let mut total = 0usize;
        for strip in strip_sieve.iter_strips() {
            total += strip.count();
        }

        // Compare with OctantBitmap
        let sieve = SegmentedSieve::new();
        let primes = sieve.sieve(norm_bound);
        let bitmap = generate_gaussian_primes(&primes, norm_bound);

        assert_eq!(
            total,
            bitmap.count(),
            "Strip total {} != OctantBitmap count {} at norm {}",
            total,
            bitmap.count(),
            norm_bound
        );
    }

    #[test]
    fn test_strip_total_matches_octant_bitmap_norm_1e6() {
        let norm_bound = 1_000_000u64;
        let strip_sieve = StripSieve::new(norm_bound, 100);

        let mut total = 0usize;
        for strip in strip_sieve.iter_strips() {
            total += strip.count();
        }

        let sieve = SegmentedSieve::new();
        let primes = sieve.sieve(norm_bound);
        let bitmap = generate_gaussian_primes(&primes, norm_bound);

        assert_eq!(
            total,
            bitmap.count(),
            "Strip total {} != OctantBitmap count {} at norm {}",
            total,
            bitmap.count(),
            norm_bound
        );
    }

    /// Strip at b=0 should contain inert primes
    #[test]
    fn test_strip_b0_has_inert_primes() {
        let norm_bound = 100u64;
        let strip_sieve = StripSieve::new(norm_bound, 5);
        let strip = strip_sieve.generate_strip(0);

        // Inert primes <= sqrt(100) = 10: 3, 7
        assert!(
            strip.is_prime(3, 0),
            "strip should contain inert prime (3,0)"
        );
        assert!(
            strip.is_prime(7, 0),
            "strip should contain inert prime (7,0)"
        );
    }

    /// Strip containing b=1 should have (1,1) from p=2
    #[test]
    fn test_strip_b1_has_ramified() {
        let norm_bound = 100u64;
        let strip_sieve = StripSieve::new(norm_bound, 5);
        let strip = strip_sieve.generate_strip(0); // b=0..5 includes b=1
        assert!(strip.is_prime(1, 1), "strip should contain (1,1) from p=2");
    }

    /// Different strip heights should give same total
    #[test]
    fn test_different_strip_heights_same_total() {
        let norm_bound = 100_000u64;

        let total_h10 = {
            let ss = StripSieve::new(norm_bound, 10);
            ss.iter_strips().map(|s| s.count()).sum::<usize>()
        };
        let total_h50 = {
            let ss = StripSieve::new(norm_bound, 50);
            ss.iter_strips().map(|s| s.count()).sum::<usize>()
        };
        let total_h200 = {
            let ss = StripSieve::new(norm_bound, 200);
            ss.iter_strips().map(|s| s.count()).sum::<usize>()
        };

        assert_eq!(total_h10, total_h50, "strip height 10 vs 50 mismatch");
        assert_eq!(total_h50, total_h200, "strip height 50 vs 200 mismatch");
    }

    /// Verify specific split prime placement
    #[test]
    fn test_split_prime_placement() {
        let norm_bound = 100u64;
        let strip_sieve = StripSieve::new(norm_bound, 100); // single strip covers all
        let strip = strip_sieve.generate_strip(0);

        // p=5: cornacchia gives (2,1), so (2,1) should be in strip
        assert!(strip.is_prime(2, 1), "should have (2,1) from p=5");
        // p=13: cornacchia gives (3,2)
        assert!(strip.is_prime(3, 2), "should have (3,2) from p=13");
        // p=17: cornacchia gives (4,1)
        assert!(strip.is_prime(4, 1), "should have (4,1) from p=17");
    }

    /// Primes iterator should yield valid octant coordinates
    #[test]
    fn test_iter_primes_valid() {
        let norm_bound = 10_000u64;
        let strip_sieve = StripSieve::new(norm_bound, 50);

        for strip in strip_sieve.iter_strips() {
            for (a, b) in strip.iter_primes() {
                assert!(a >= b, "octant violation: a={} < b={}", a, b);
                assert!(a > 0, "a must be positive");
                let norm = a * a + b * b;
                assert!(
                    norm <= norm_bound,
                    "norm {} exceeds bound {}",
                    norm,
                    norm_bound
                );
            }
        }
    }
}
