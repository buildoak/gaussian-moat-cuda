use rayon::prelude::*;

/// Segmented Sieve of Eratosthenes with 16KB segments for L1 cache fit.
pub struct SegmentedSieve {
    segment_size: usize,
}

impl Default for SegmentedSieve {
    fn default() -> Self {
        Self::new()
    }
}

impl SegmentedSieve {
    pub fn new() -> Self {
        Self {
            segment_size: 16384,
        } // 16KB = 16384 bytes, one byte per number
    }

    pub fn simple_sieve(limit: u64) -> Vec<u64> {
        if limit < 2 {
            return Vec::new();
        }

        let n = limit as usize;
        let mut composite = vec![0u8; n + 1];
        composite[0] = 1;
        composite[1] = 1;

        let sqrt_limit = (limit as f64).sqrt() as usize;
        for i in 2..=sqrt_limit {
            if composite[i] == 0 {
                let mut j = i * i;
                while j <= n {
                    composite[j] = 1;
                    j += i;
                }
            }
        }

        composite
            .iter()
            .enumerate()
            .skip(2)
            .filter_map(|(idx, &is_comp)| if is_comp == 0 { Some(idx as u64) } else { None })
            .collect()
    }

    /// Sieve primes in the range [lo, hi] (inclusive).
    /// Requires base primes up to sqrt(hi); these are computed internally.
    pub fn sieve_range(&self, lo: u64, hi: u64) -> Vec<u64> {
        let sqrt_hi = (hi as f64).sqrt() as u64;
        let base_primes = Self::simple_sieve(sqrt_hi);
        self.sieve_range_with_base_primes(lo, hi, &base_primes)
    }

    /// Sieve primes in the range [lo, hi] (inclusive) with caller-provided base primes.
    /// `base_primes` must include all primes <= sqrt(hi).
    pub fn sieve_range_with_base_primes(&self, lo: u64, hi: u64, base_primes: &[u64]) -> Vec<u64> {
        if lo > hi || hi < 2 {
            return Vec::new();
        }

        let sqrt_hi = (hi as f64).sqrt() as u64;

        // Collect small primes that fall within [lo, hi] from the base set.
        let mut result = Vec::new();
        for &p in base_primes {
            if p > sqrt_hi {
                break;
            }
            if p >= lo {
                result.push(p);
            }
        }

        // Now sieve segments above sqrt_hi.
        let seg_start = sqrt_hi.saturating_add(1).max(lo);
        if seg_start > hi {
            return result;
        }

        let segment_size = self.segment_size as u64;
        let mut seg_lo = seg_start;
        while seg_lo <= hi {
            let seg_hi = seg_lo
                .saturating_add(segment_size.saturating_sub(1))
                .min(hi);
            let len = (seg_hi - seg_lo + 1) as usize;
            let mut composite = vec![0u8; len];

            for &p in base_primes {
                let p_sq = p * p;
                if p_sq > seg_hi {
                    break;
                }

                let mut first = if seg_lo <= p_sq {
                    p_sq
                } else {
                    let rem = seg_lo % p;
                    if rem == 0 { seg_lo } else { seg_lo + (p - rem) }
                };

                while first <= seg_hi {
                    composite[(first - seg_lo) as usize] = 1;
                    first += p;
                }
            }

            for (idx, &is_comp) in composite.iter().enumerate() {
                if is_comp == 0 {
                    let n = seg_lo + idx as u64;
                    if n >= 2 {
                        result.push(n);
                    }
                }
            }

            match seg_lo.checked_add(segment_size) {
                Some(next) => seg_lo = next,
                None => break,
            }
        }

        result
    }

    /// Sieve all primes up to bound (inclusive).
    pub fn sieve(&self, bound: u64) -> Vec<u64> {
        if bound < 2 {
            return Vec::new();
        }

        let sqrt_bound = (bound as f64).sqrt() as u64;
        let mut primes = Self::simple_sieve(sqrt_bound);

        let start = sqrt_bound.saturating_add(1);
        if start > bound {
            return primes;
        }

        let segment_size = self.segment_size as u64;
        let mut segment_starts = Vec::new();
        let mut lo = start;
        while lo <= bound {
            segment_starts.push(lo);
            match lo.checked_add(segment_size) {
                Some(next) => lo = next,
                None => break,
            }
        }

        let mut segment_primes: Vec<Vec<u64>> = segment_starts
            .par_iter()
            .map(|&seg_lo| {
                let seg_hi = seg_lo
                    .saturating_add(segment_size.saturating_sub(1))
                    .min(bound);
                let len = (seg_hi - seg_lo + 1) as usize;
                let mut composite = vec![0u8; len];

                for &p in &primes {
                    let p_sq = p * p;
                    if p_sq > seg_hi {
                        break;
                    }

                    let mut first = if seg_lo <= p_sq {
                        p_sq
                    } else {
                        let rem = seg_lo % p;
                        if rem == 0 {
                            seg_lo
                        } else {
                            seg_lo + (p - rem)
                        }
                    };

                    while first <= seg_hi {
                        composite[(first - seg_lo) as usize] = 1;
                        first += p;
                    }
                }

                let mut out = Vec::new();
                for (idx, &is_comp) in composite.iter().enumerate() {
                    if is_comp == 0 {
                        let n = seg_lo + idx as u64;
                        if n >= 2 {
                            out.push(n);
                        }
                    }
                }

                out
            })
            .collect();

        for mut seg in segment_primes.drain(..) {
            primes.append(&mut seg);
        }

        primes
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_first_20_primes() {
        let sieve = SegmentedSieve::new();
        let primes = sieve.sieve(71);
        let first_20: Vec<u64> = primes.iter().copied().take(20).collect();
        assert_eq!(
            first_20,
            vec![2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37, 41, 43, 47, 53, 59, 61, 67, 71]
        );
    }

    #[test]
    fn test_prime_count_1e4() {
        let sieve = SegmentedSieve::new();
        let primes = sieve.sieve(10_000);
        assert_eq!(primes.len(), 1229, "pi(10^4) should be 1229");
    }

    #[test]
    fn test_prime_count_1e5() {
        let sieve = SegmentedSieve::new();
        let primes = sieve.sieve(100_000);
        assert_eq!(primes.len(), 9592, "pi(10^5) should be 9592");
    }

    #[test]
    fn test_prime_count_1e6() {
        let sieve = SegmentedSieve::new();
        let primes = sieve.sieve(1_000_000);
        assert_eq!(primes.len(), 78498, "pi(10^6) should be 78498");
    }

    #[test]
    fn test_prime_count_1e7() {
        let sieve = SegmentedSieve::new();
        let primes = sieve.sieve(10_000_000);
        assert_eq!(primes.len(), 664579, "pi(10^7) should be 664579");
    }

    #[test]
    fn test_small_bounds() {
        let sieve = SegmentedSieve::new();
        assert_eq!(sieve.sieve(0), vec![]);
        assert_eq!(sieve.sieve(1), vec![]);
        assert_eq!(sieve.sieve(2), vec![2]);
        assert_eq!(sieve.sieve(3), vec![2, 3]);
    }

    #[test]
    fn test_primes_are_sorted() {
        let sieve = SegmentedSieve::new();
        let primes = sieve.sieve(100_000);
        for w in primes.windows(2) {
            assert!(w[0] < w[1], "primes must be strictly increasing");
        }
    }
}
