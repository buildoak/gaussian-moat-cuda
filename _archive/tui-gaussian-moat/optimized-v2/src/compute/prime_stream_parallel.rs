use rayon::prelude::*;

use super::gaussian_gen::cornacchia;
use super::prime_stream::GaussianPrime;
use super::rational_sieve::SegmentedSieve;

const DEFAULT_SEGMENT_SIZE: u64 = 10_000_000;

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

#[inline]
fn lower_bound(sorted: &[u64], target: u64) -> usize {
    sorted.partition_point(|&x| x < target)
}

#[inline]
fn upper_bound(sorted: &[u64], target: u64) -> usize {
    sorted.partition_point(|&x| x <= target)
}

fn generate_segment(rational_primes: &[u64], lo: u64, hi: u64) -> Vec<GaussianPrime> {
    if lo > hi || hi < 2 {
        return Vec::new();
    }

    let mut out = Vec::new();

    if (lo..=hi).contains(&2) {
        out.push(GaussianPrime {
            a: 1,
            b: 1,
            norm: 2,
        });
    }

    // Split primes: p ≡ 1 mod 4 contribute at norm p.
    if hi >= 3 {
        let split_lo = lo.max(3);
        let start = lower_bound(rational_primes, split_lo);
        let end = upper_bound(rational_primes, hi);
        for &p in &rational_primes[start..end] {
            if p % 4 == 1 {
                let (a, b) = cornacchia(p);
                out.push(GaussianPrime {
                    a: to_i32(a, "a"),
                    b: to_i32(b, "b"),
                    norm: p,
                });
            }
        }
    }

    // Inert primes: p ≡ 3 mod 4 contribute at norm p^2.
    let inert_p_min = isqrt_ceil(lo.max(1));
    let inert_p_max = isqrt_floor(hi);
    if inert_p_min <= inert_p_max {
        let start = lower_bound(rational_primes, inert_p_min);
        let end = upper_bound(rational_primes, inert_p_max);
        for &p in &rational_primes[start..end] {
            if p % 4 == 3 {
                let norm = (p as u128) * (p as u128);
                if norm >= lo as u128 && norm <= hi as u128 {
                    out.push(GaussianPrime {
                        a: to_i32(p, "p"),
                        b: 0,
                        norm: norm as u64,
                    });
                }
            }
        }
    }

    out
}

fn generate_sorted_primes_parallel_in_band(
    lower_norm: u64,
    upper_norm: u64,
    segment_size: u64,
) -> Vec<GaussianPrime> {
    if lower_norm > upper_norm || upper_norm < 2 {
        return Vec::new();
    }

    let segment_size = segment_size.max(1);
    let sieve = SegmentedSieve::new();
    let all_rational_primes = sieve.sieve(upper_norm);

    let mut segments = Vec::new();
    let mut lo = lower_norm;
    loop {
        let hi = lo
            .saturating_add(segment_size.saturating_sub(1))
            .min(upper_norm);
        segments.push((lo, hi));
        if hi >= upper_norm {
            break;
        }
        lo = hi.saturating_add(1);
    }

    let mut all_gaussian: Vec<GaussianPrime> = segments
        .par_iter()
        .flat_map(|(lo, hi)| generate_segment(&all_rational_primes, *lo, *hi))
        .collect();

    all_gaussian.sort_unstable();
    all_gaussian
}

/// Generate all Gaussian primes in first octant with norm <= norm_bound, sorted by norm.
/// Uses a segment-parallel approach with Rayon and a global final sort.
pub fn generate_sorted_primes_parallel(norm_bound: u64) -> Vec<GaussianPrime> {
    generate_sorted_primes_parallel_in_band(0, norm_bound, DEFAULT_SEGMENT_SIZE)
}

/// Default segment size for the streaming iterator (100M norm range per segment).
const DEFAULT_STREAMING_SEGMENT_SIZE: u64 = 100_000_000;
const PARALLEL_SEGMENT_THRESHOLD: u64 = 1_000_000;

/// Iterator that yields Gaussian primes in ascending norm order, one segment at a time.
/// Only one segment's worth of primes is held in memory at any time.
/// Within each segment, primes are sorted by norm. Between segments, norm ranges
/// don't overlap, so global ascending order is maintained automatically.
pub struct SegmentedPrimeStream {
    /// Upper bound on norms (None = open-ended, controlled by `set_norm_bound`).
    norm_bound: Option<u64>,
    /// Norm-range width per segment.
    segment_size: u64,
    /// Start of the next segment to generate.
    next_lo: u64,
    /// Buffer of primes for the current segment, sorted by norm.
    segment_buffer: Vec<GaussianPrime>,
    /// Current read position within buffer.
    buffer_index: usize,
    /// Cached rational base primes for segmented sieving, up to cached_base_primes_limit.
    cached_base_primes: Vec<u64>,
    /// Largest floor(sqrt(n)) currently covered by cached_base_primes.
    cached_base_primes_limit: u64,
    /// Whether the stream has been exhausted.
    exhausted: bool,
}

impl SegmentedPrimeStream {
    #[inline]
    fn bounded_cache(norm_bound: u64) -> (Vec<u64>, u64) {
        let sqrt_norm_bound = isqrt_floor(norm_bound);
        (
            SegmentedSieve::simple_sieve(sqrt_norm_bound),
            sqrt_norm_bound,
        )
    }

    /// Create a streaming prime iterator for primes up to `norm_bound`.
    pub fn new(norm_bound: u64) -> Self {
        let (cached_base_primes, cached_base_primes_limit) = Self::bounded_cache(norm_bound);
        Self {
            norm_bound: Some(norm_bound),
            segment_size: DEFAULT_STREAMING_SEGMENT_SIZE,
            next_lo: 0,
            segment_buffer: Vec::new(),
            buffer_index: 0,
            cached_base_primes,
            cached_base_primes_limit,
            exhausted: false,
        }
    }

    /// Create a streaming prime iterator with a custom segment size.
    pub fn new_with_segment_size(norm_bound: u64, segment_size: u64) -> Self {
        let (cached_base_primes, cached_base_primes_limit) = Self::bounded_cache(norm_bound);
        Self {
            norm_bound: Some(norm_bound),
            segment_size: segment_size.max(1),
            next_lo: 0,
            segment_buffer: Vec::new(),
            buffer_index: 0,
            cached_base_primes,
            cached_base_primes_limit,
            exhausted: false,
        }
    }

    /// Create a streaming prime iterator for a band [lower_norm, upper_norm].
    pub fn new_band(lower_norm: u64, upper_norm: u64) -> Self {
        let (cached_base_primes, cached_base_primes_limit) = Self::bounded_cache(upper_norm);
        Self {
            norm_bound: Some(upper_norm),
            segment_size: DEFAULT_STREAMING_SEGMENT_SIZE,
            next_lo: lower_norm,
            segment_buffer: Vec::new(),
            buffer_index: 0,
            cached_base_primes,
            cached_base_primes_limit,
            exhausted: false,
        }
    }

    /// Create an open-ended streaming prime iterator (no upper bound).
    /// Generates primes indefinitely until the consumer stops.
    pub fn open_ended() -> Self {
        Self {
            norm_bound: None,
            segment_size: DEFAULT_STREAMING_SEGMENT_SIZE,
            next_lo: 0,
            segment_buffer: Vec::new(),
            buffer_index: 0,
            cached_base_primes: Vec::new(),
            cached_base_primes_limit: 0,
            exhausted: false,
        }
    }

    /// Create an open-ended streaming prime iterator with a custom segment size.
    pub fn open_ended_with_segment_size(segment_size: u64) -> Self {
        Self {
            norm_bound: None,
            segment_size: segment_size.max(1),
            next_lo: 0,
            segment_buffer: Vec::new(),
            buffer_index: 0,
            cached_base_primes: Vec::new(),
            cached_base_primes_limit: 0,
            exhausted: false,
        }
    }

    /// Create an open-ended streaming prime iterator starting from `start_norm`.
    /// Generates primes with norm >= start_norm indefinitely.
    pub fn open_ended_from(start_norm: u64) -> Self {
        Self {
            norm_bound: None,
            segment_size: DEFAULT_STREAMING_SEGMENT_SIZE,
            next_lo: start_norm,
            segment_buffer: Vec::new(),
            buffer_index: 0,
            cached_base_primes: Vec::new(),
            cached_base_primes_limit: 0,
            exhausted: false,
        }
    }

    /// Generate the next segment of primes.
    /// Returns false if there are no more segments to generate (norm_bound reached).
    fn fill_next_segment(&mut self) -> bool {
        if self.exhausted {
            return false;
        }

        let lo = self.next_lo;
        let hi = match self.norm_bound {
            Some(bound) => {
                if lo > bound {
                    self.exhausted = true;
                    return false;
                }
                lo.saturating_add(self.segment_size.saturating_sub(1))
                    .min(bound)
            }
            None => lo.saturating_add(self.segment_size.saturating_sub(1)),
        };

        if lo > hi {
            self.exhausted = true;
            return false;
        }

        let sieve = SegmentedSieve::new();
        self.segment_buffer.clear();

        let sqrt_hi = isqrt_floor(hi);
        if self.cached_base_primes_limit < sqrt_hi {
            self.cached_base_primes = SegmentedSieve::simple_sieve(sqrt_hi);
            self.cached_base_primes_limit = sqrt_hi;
        }

        let segment_width = hi.saturating_sub(lo).saturating_add(1);
        if segment_width > PARALLEL_SEGMENT_THRESHOLD && rayon::current_num_threads() > 1 {
            let thread_count = rayon::current_num_threads().max(1);
            let lo128 = lo as u128;
            let span = (hi as u128) - lo128 + 1;
            let thread_count_128 = thread_count as u128;
            let sub_ranges: Vec<(u64, u64)> = (0..thread_count)
                .filter_map(|idx| {
                    let idx = idx as u128;
                    let sub_lo = lo128 + (idx * span) / thread_count_128;
                    let sub_hi_exclusive = lo128 + ((idx + 1) * span) / thread_count_128;
                    if sub_lo < sub_hi_exclusive {
                        Some((sub_lo as u64, (sub_hi_exclusive - 1) as u64))
                    } else {
                        None
                    }
                })
                .collect();
            let base_primes = &self.cached_base_primes;

            let mut chunks: Vec<Vec<GaussianPrime>> = sub_ranges
                .par_iter()
                .map(|(sub_lo, sub_hi)| {
                    let mut out = Vec::new();
                    let sub_lo = *sub_lo;
                    let sub_hi = *sub_hi;

                    if (sub_lo..=sub_hi).contains(&2) {
                        out.push(GaussianPrime {
                            a: 1,
                            b: 1,
                            norm: 2,
                        });
                    }

                    if sub_hi >= 3 {
                        let split_lo = sub_lo.max(3);
                        let rational_in_range =
                            sieve.sieve_range_with_base_primes(split_lo, sub_hi, base_primes);
                        for &p in &rational_in_range {
                            if p % 4 == 1 {
                                let (a, b) = cornacchia(p);
                                out.push(GaussianPrime {
                                    a: to_i32(a, "a"),
                                    b: to_i32(b, "b"),
                                    norm: p,
                                });
                            }
                        }
                    }

                    let inert_p_min = isqrt_ceil(sub_lo.max(1)).max(3);
                    let inert_p_max = isqrt_floor(sub_hi);
                    if inert_p_min <= inert_p_max {
                        let inert_rationals = sieve.sieve_range_with_base_primes(
                            inert_p_min,
                            inert_p_max,
                            base_primes,
                        );
                        for &p in &inert_rationals {
                            if p % 4 == 3 {
                                let norm = (p as u128) * (p as u128);
                                if norm >= sub_lo as u128 && norm <= sub_hi as u128 {
                                    out.push(GaussianPrime {
                                        a: to_i32(p, "p"),
                                        b: 0,
                                        norm: norm as u64,
                                    });
                                }
                            }
                        }
                    }

                    out
                })
                .collect();

            for mut chunk in chunks.drain(..) {
                self.segment_buffer.append(&mut chunk);
            }
        } else {
            if (lo..=hi).contains(&2) {
                self.segment_buffer.push(GaussianPrime {
                    a: 1,
                    b: 1,
                    norm: 2,
                });
            }

            if hi >= 3 {
                let split_lo = lo.max(3);
                let rational_in_range =
                    sieve.sieve_range_with_base_primes(split_lo, hi, &self.cached_base_primes);
                for &p in &rational_in_range {
                    if p % 4 == 1 {
                        let (a, b) = cornacchia(p);
                        self.segment_buffer.push(GaussianPrime {
                            a: to_i32(a, "a"),
                            b: to_i32(b, "b"),
                            norm: p,
                        });
                    }
                }
            }

            let inert_p_min = isqrt_ceil(lo.max(1)).max(3);
            let inert_p_max = isqrt_floor(hi);
            if inert_p_min <= inert_p_max {
                let inert_rationals = sieve.sieve_range_with_base_primes(
                    inert_p_min,
                    inert_p_max,
                    &self.cached_base_primes,
                );
                for &p in &inert_rationals {
                    if p % 4 == 3 {
                        let norm = (p as u128) * (p as u128);
                        if norm >= lo as u128 && norm <= hi as u128 {
                            self.segment_buffer.push(GaussianPrime {
                                a: to_i32(p, "p"),
                                b: 0,
                                norm: norm as u64,
                            });
                        }
                    }
                }
            }
        }

        self.segment_buffer.sort_unstable();
        self.buffer_index = 0;

        // Advance to next segment.
        if hi >= self.norm_bound.unwrap_or(u64::MAX) {
            self.exhausted = true;
        } else {
            self.next_lo = hi.saturating_add(1);
        }

        !self.segment_buffer.is_empty()
    }
}

impl Iterator for SegmentedPrimeStream {
    type Item = (i32, i32, u64);

    fn next(&mut self) -> Option<Self::Item> {
        loop {
            if let Some(gp) = self.segment_buffer.get(self.buffer_index).copied() {
                self.buffer_index += 1;
                return Some((gp.a, gp.b, gp.norm));
            }
            // Current buffer exhausted, try to fill the next segment.
            if !self.fill_next_segment() {
                return None;
            }
        }
    }
}

/// Iterator that yields Gaussian primes in ascending norm order.
/// Uses a parallel precomputation and sorted in-memory buffer.
pub struct ParallelPrimeStream {
    primes: Vec<GaussianPrime>,
    index: usize,
}

impl ParallelPrimeStream {
    /// Create a prime stream that generates primes up to the given norm bound.
    pub fn new(norm_bound: u64) -> Self {
        Self {
            primes: generate_sorted_primes_parallel(norm_bound),
            index: 0,
        }
    }

    /// Create a prime stream that generates primes up to the given norm bound,
    /// using a caller-provided segment size.
    pub fn new_with_segment_size(norm_bound: u64, segment_size: u64) -> Self {
        Self {
            primes: generate_sorted_primes_parallel_in_band(0, norm_bound, segment_size),
            index: 0,
        }
    }

    /// Create a prime stream for the upper-bound variant:
    /// only generates primes in the band [lower_norm, upper_norm].
    pub fn new_band(lower_norm: u64, upper_norm: u64) -> Self {
        Self {
            primes: generate_sorted_primes_parallel_in_band(
                lower_norm,
                upper_norm,
                DEFAULT_SEGMENT_SIZE,
            ),
            index: 0,
        }
    }
}

impl Iterator for ParallelPrimeStream {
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
    use crate::compute::prime_stream::PrimeStream;

    #[test]
    fn test_parallel_matches_sequential() {
        let bound = 100_000u64;
        let sequential: Vec<(i32, i32, u64)> = PrimeStream::new(bound).collect();
        let parallel: Vec<(i32, i32, u64)> = ParallelPrimeStream::new(bound).collect();
        assert_eq!(parallel, sequential);
    }

    #[test]
    fn test_parallel_ordering() {
        let primes = generate_sorted_primes_parallel(100_000);
        for pair in primes.windows(2) {
            assert!(pair[0].norm <= pair[1].norm, "norms are not non-decreasing");
        }
    }

    #[test]
    fn test_parallel_band() {
        let lower = 40u64;
        let upper = 60u64;
        let sequential: Vec<(i32, i32, u64)> = PrimeStream::new_band(lower, upper).collect();
        let parallel: Vec<(i32, i32, u64)> = ParallelPrimeStream::new_band(lower, upper).collect();
        assert_eq!(parallel, sequential);
    }

    #[test]
    fn test_segmented_matches_parallel_small() {
        let bound = 100_000u64;
        let parallel: Vec<(i32, i32, u64)> = ParallelPrimeStream::new(bound).collect();
        let segmented: Vec<(i32, i32, u64)> = SegmentedPrimeStream::new(bound).collect();
        assert_eq!(
            segmented, parallel,
            "segmented stream must match parallel stream"
        );
    }

    #[test]
    fn test_segmented_matches_parallel_medium() {
        let bound = 1_000_000u64;
        let parallel: Vec<(i32, i32, u64)> = ParallelPrimeStream::new(bound).collect();
        let segmented: Vec<(i32, i32, u64)> = SegmentedPrimeStream::new(bound).collect();
        assert_eq!(
            segmented.len(),
            parallel.len(),
            "count mismatch: segmented={} vs parallel={}",
            segmented.len(),
            parallel.len()
        );
        assert_eq!(segmented, parallel);
    }

    #[test]
    fn test_segmented_small_segment_size() {
        // Use a very small segment size to exercise segment boundaries.
        let bound = 100_000u64;
        let parallel: Vec<(i32, i32, u64)> = ParallelPrimeStream::new(bound).collect();
        let segmented: Vec<(i32, i32, u64)> =
            SegmentedPrimeStream::new_with_segment_size(bound, 1000).collect();
        assert_eq!(segmented, parallel, "tiny segments must match batch");
    }

    #[test]
    fn test_segmented_ordering() {
        let primes: Vec<(i32, i32, u64)> = SegmentedPrimeStream::new(100_000).collect();
        for pair in primes.windows(2) {
            assert!(
                pair[0].2 <= pair[1].2,
                "norms not non-decreasing: {} > {}",
                pair[0].2,
                pair[1].2
            );
        }
    }

    #[test]
    fn test_segmented_band() {
        let lower = 40u64;
        let upper = 60u64;
        let parallel: Vec<(i32, i32, u64)> = ParallelPrimeStream::new_band(lower, upper).collect();
        let segmented: Vec<(i32, i32, u64)> =
            SegmentedPrimeStream::new_band(lower, upper).collect();
        assert_eq!(segmented, parallel);
    }

    #[test]
    fn test_segmented_open_ended() {
        // Open-ended stream should produce the same first N primes as a bounded stream.
        let bound = 50_000u64;
        let bounded: Vec<(i32, i32, u64)> = SegmentedPrimeStream::new(bound).collect();
        let open: Vec<(i32, i32, u64)> = SegmentedPrimeStream::open_ended()
            .take_while(|&(_, _, norm)| norm <= bound)
            .collect();
        assert_eq!(
            open, bounded,
            "open-ended stream must match bounded up to same norm"
        );
    }
}
