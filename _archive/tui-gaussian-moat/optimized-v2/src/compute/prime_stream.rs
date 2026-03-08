use super::gaussian_gen::cornacchia;
use super::rational_sieve::SegmentedSieve;

/// A Gaussian prime in the first octant (0 <= b <= a) with its norm.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct GaussianPrime {
    pub a: i32,
    pub b: i32,
    pub norm: u64,
}

impl GaussianPrime {
    pub const fn new(a: i32, b: i32, norm: u64) -> Self {
        Self { a, b, norm }
    }

    pub fn from_coords(a: i32, b: i32) -> Self {
        let aa = a as i64;
        let bb = b as i64;
        Self {
            a,
            b,
            norm: (aa * aa + bb * bb) as u64,
        }
    }
}

impl From<(i32, i32)> for GaussianPrime {
    fn from(value: (i32, i32)) -> Self {
        Self::from_coords(value.0, value.1)
    }
}

impl From<(i32, i32, u64)> for GaussianPrime {
    fn from(value: (i32, i32, u64)) -> Self {
        Self::new(value.0, value.1, value.2)
    }
}

impl PartialOrd for GaussianPrime {
    fn partial_cmp(&self, other: &Self) -> Option<std::cmp::Ordering> {
        Some(self.cmp(other))
    }
}

impl Ord for GaussianPrime {
    fn cmp(&self, other: &Self) -> std::cmp::Ordering {
        self.norm
            .cmp(&other.norm)
            .then(self.a.cmp(&other.a))
            .then(self.b.cmp(&other.b))
    }
}

#[inline]
fn to_i32(value: u64, what: &str) -> i32 {
    i32::try_from(value).unwrap_or_else(|_| panic!("{what}={value} does not fit in i32"))
}

#[inline]
fn isqrt_floor(n: u64) -> u64 {
    let mut x = (n as f64).sqrt() as u64;
    while (x as u128 + 1) * (x as u128 + 1) <= n as u128 {
        x += 1;
    }
    while (x as u128) * (x as u128) > n as u128 {
        x -= 1;
    }
    x
}

#[inline]
fn isqrt_ceil(n: u64) -> u64 {
    let floor = isqrt_floor(n);
    if (floor as u128) * (floor as u128) == n as u128 {
        floor
    } else {
        floor + 1
    }
}

fn generate_sorted_primes_in_band(lower_norm: u64, upper_norm: u64) -> Vec<GaussianPrime> {
    if lower_norm > upper_norm || upper_norm < 2 {
        return Vec::new();
    }

    let sieve = SegmentedSieve::new();
    let rational_primes = sieve.sieve(upper_norm);

    let mut out = Vec::new();
    let inert_p_min = isqrt_ceil(lower_norm.max(1));
    let inert_p_max = isqrt_floor(upper_norm);

    for &p in &rational_primes {
        if p == 2 {
            if (lower_norm..=upper_norm).contains(&2) {
                out.push(GaussianPrime {
                    a: 1,
                    b: 1,
                    norm: 2,
                });
            }
            continue;
        }

        if p % 4 == 1 {
            if (lower_norm..=upper_norm).contains(&p) {
                let (a, b) = cornacchia(p);
                out.push(GaussianPrime {
                    a: to_i32(a, "a"),
                    b: to_i32(b, "b"),
                    norm: p,
                });
            }
        } else if p % 4 == 3 && p >= inert_p_min && p <= inert_p_max {
            let norm = (p as u128) * (p as u128);
            if norm >= lower_norm as u128 && norm <= upper_norm as u128 {
                out.push(GaussianPrime {
                    a: to_i32(p, "p"),
                    b: 0,
                    norm: norm as u64,
                });
            }
        }
    }

    out.sort_unstable();
    out
}

/// Generate all Gaussian primes in first octant with norm <= norm_bound, sorted by norm.
/// This is the simple batch approach: collect all primes, then sort.
pub fn generate_sorted_primes(norm_bound: u64) -> Vec<GaussianPrime> {
    generate_sorted_primes_in_band(0, norm_bound)
}

/// Iterator that yields Gaussian primes in ascending norm order.
/// Uses a sorted in-memory buffer for simplicity.
pub struct PrimeStream {
    primes: Vec<GaussianPrime>,
    index: usize,
}

impl PrimeStream {
    /// Create a prime stream that generates primes up to the given norm bound.
    pub fn new(norm_bound: u64) -> Self {
        Self {
            primes: generate_sorted_primes(norm_bound),
            index: 0,
        }
    }

    /// Create a prime stream for the upper-bound variant:
    /// only generates primes in the band [lower_norm, upper_norm].
    pub fn new_band(lower_norm: u64, upper_norm: u64) -> Self {
        Self {
            primes: generate_sorted_primes_in_band(lower_norm, upper_norm),
            index: 0,
        }
    }
}

impl Iterator for PrimeStream {
    type Item = (i32, i32, u64); // (a, b, norm)

    fn next(&mut self) -> Option<Self::Item> {
        let gp = self.primes.get(self.index).copied()?;
        self.index += 1;
        Some((gp.a, gp.b, gp.norm))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_first_few_primes() {
        let first_10: Vec<(i32, i32, u64)> = PrimeStream::new(53).take(10).collect();
        let expected = vec![
            (1, 1, 2),
            (2, 1, 5),
            (3, 0, 9),
            (3, 2, 13),
            (4, 1, 17),
            (5, 2, 29),
            (6, 1, 37),
            (5, 4, 41),
            (7, 0, 49),
            (7, 2, 53),
        ];
        assert_eq!(first_10, expected);
    }

    #[test]
    fn test_norm_ordering() {
        let primes = generate_sorted_primes(1000);
        for pair in primes.windows(2) {
            assert!(pair[0].norm <= pair[1].norm, "norms are not non-decreasing");
        }
    }

    #[test]
    fn test_count_small() {
        let cases = [(1u64, 0usize), (2, 1), (10, 3), (30, 6), (50, 9), (100, 14)];

        for (bound, expected_count) in cases {
            let got = generate_sorted_primes(bound).len();
            assert_eq!(
                got, expected_count,
                "count mismatch for norm <= {}: got {}, expected {}",
                bound, got, expected_count
            );
        }
    }

    #[test]
    fn test_band_generation() {
        let lower = 40u64;
        let upper = 60u64;
        let band: Vec<(i32, i32, u64)> = PrimeStream::new_band(lower, upper).collect();

        assert!(band
            .iter()
            .all(|(_, _, norm)| *norm >= lower && *norm <= upper));

        let full_filtered: Vec<(i32, i32, u64)> = PrimeStream::new(upper)
            .filter(|(_, _, norm)| *norm >= lower)
            .collect();
        assert_eq!(band, full_filtered);

        let expected = vec![(5, 4, 41), (7, 0, 49), (7, 2, 53)];
        assert_eq!(band, expected);
    }

    #[test]
    fn test_inert_primes_included() {
        let stream: Vec<(i32, i32, u64)> = PrimeStream::new(130).collect();
        assert!(stream.contains(&(3, 0, 9)));
        assert!(stream.contains(&(7, 0, 49)));
        assert!(stream.contains(&(11, 0, 121)));
    }
}
