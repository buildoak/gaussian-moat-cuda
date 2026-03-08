use std::cmp::Reverse;
use std::collections::{BinaryHeap, VecDeque};

use rayon::prelude::*;

use crate::math::cornacchia::cornacchia;
use crate::math::gaussian::GaussianPrime;

const DEFAULT_SEGMENT_NORM_SPAN: u64 = 1 << 18; // 262_144 — smaller segments = less bucket overhead
const PARALLEL_BATCH_SIZE: usize = 128; // more segments per batch for parallelism
/// L1 cache sub-segment size for small prime sieving.
/// Apple M-series has 128KB L1d per performance core, 64KB per efficiency core.
/// Use 32KB to be safe across all core types.
const L1_SUBSEGMENT: usize = 1 << 15; // 32_768

#[derive(Clone, Copy, Debug)]
struct BufferedPrime {
    prime: GaussianPrime,
    a: i32,
    b: i32,
    norm: u64,
}

/// Pre-computed bucket entries for large primes hitting a specific segment.
/// Each entry is the offset within the segment's composite array where the prime lands.
struct SegmentBuckets {
    /// (prime_value, first_hit_offset_in_segment) pairs
    hits: Vec<(u64, usize)>,
}

pub struct SegmentedPrimeStream {
    norm_bound: u64,
    _k_squared: u64,
    segment_norm_span: u64,
    next_segment_lo: u64,
    base_primes: Vec<u64>,
    /// Index into base_primes: primes at indices [0, small_prime_count) have p <= segment_norm_span
    small_prime_count: usize,
    buffer: VecDeque<BufferedPrime>,
    exhausted: bool,
}

impl SegmentedPrimeStream {
    pub fn new(norm_bound: u64, k_squared: u64) -> Self {
        Self::new_with_start(0, norm_bound, k_squared)
    }

    /// Create a stream that yields primes in [start_norm, norm_bound]
    pub fn new_with_start(start_norm: u64, norm_bound: u64, k_squared: u64) -> Self {
        let base_primes = simple_sieve(isqrt(norm_bound));
        let segment_norm_span = DEFAULT_SEGMENT_NORM_SPAN;
        let small_prime_count = base_primes
            .partition_point(|&p| p <= segment_norm_span);
        Self {
            norm_bound,
            _k_squared: k_squared,
            segment_norm_span,
            next_segment_lo: start_norm,
            base_primes,
            small_prime_count,
            buffer: VecDeque::new(),
            exhausted: false,
        }
    }

    #[cfg(test)]
    fn new_with_segment_span(norm_bound: u64, k_squared: u64, segment_norm_span: u64) -> Self {
        let mut stream = Self::new(norm_bound, k_squared);
        stream.segment_norm_span = segment_norm_span.max(1);
        // Recompute small_prime_count for the new segment span
        stream.small_prime_count = stream
            .base_primes
            .partition_point(|&p| p <= stream.segment_norm_span);
        stream
    }

    fn fill_next_batch(&mut self) {
        self.buffer.clear();
        if self.exhausted {
            return;
        }
        if self.next_segment_lo > self.norm_bound {
            self.exhausted = true;
            return;
        }

        let mut segment_ranges = Vec::with_capacity(PARALLEL_BATCH_SIZE);
        let mut segment_lo = self.next_segment_lo;
        for _ in 0..PARALLEL_BATCH_SIZE {
            if segment_lo > self.norm_bound {
                break;
            }
            let segment_hi_exclusive = segment_lo
                .saturating_add(self.segment_norm_span)
                .min(self.norm_bound.saturating_add(1));
            if segment_hi_exclusive <= segment_lo {
                break;
            }
            segment_ranges.push((segment_lo, segment_hi_exclusive));
            segment_lo = segment_hi_exclusive;
        }

        if segment_ranges.is_empty() {
            self.exhausted = true;
            return;
        }

        let num_segments = segment_ranges.len();
        let large_primes = &self.base_primes[self.small_prime_count..];
        let has_large_primes = !large_primes.is_empty();

        // Pre-compute bucket assignments for large primes across all segments in this batch.
        // Each large prime p hits at most ceil(segment_span / p) + 1 positions per segment,
        // but since p > segment_span, that's at most 1 hit per segment.
        let buckets: Vec<SegmentBuckets> = if has_large_primes {
            let batch_lo = segment_ranges[0].0;
            let batch_hi = segment_ranges.last().unwrap().1;
            let span = self.segment_norm_span;

            let mut bucket_hits: Vec<Vec<(u64, usize)>> = (0..num_segments)
                .map(|_| Vec::new())
                .collect();

            for &p in large_primes {
                let p_sq = (p as u128) * (p as u128);
                // If p^2 > batch_hi, this prime and all larger ones are irrelevant
                if p_sq > (batch_hi - 1) as u128 {
                    break;
                }

                // Compute the first multiple of p >= max(seg_lo_of_batch, 2)
                let effective_lo = batch_lo.max(2);
                let first_multiple = if p_sq >= effective_lo as u128 {
                    p_sq as u64
                } else {
                    let rem = effective_lo % p;
                    if rem == 0 {
                        effective_lo
                    } else {
                        effective_lo + (p - rem)
                    }
                };

                if first_multiple >= batch_hi {
                    continue;
                }

                // Walk multiples of p within the batch, assigning each to its segment
                let mut m = first_multiple;
                while m < batch_hi {
                    // Determine which segment this multiple belongs to
                    let seg_idx = if m < segment_ranges[0].0 {
                        // Before first segment (can happen if batch_lo < 2)
                        m += p;
                        continue;
                    } else {
                        ((m - segment_ranges[0].0) / span) as usize
                    };

                    if seg_idx >= num_segments {
                        break;
                    }

                    let seg_lo = segment_ranges[seg_idx].0.max(2);
                    if m >= seg_lo {
                        let offset = (m - seg_lo) as usize;
                        bucket_hits[seg_idx].push((p, offset));
                    }

                    m += p;
                }
            }

            bucket_hits
                .into_iter()
                .map(|hits| SegmentBuckets { hits })
                .collect()
        } else {
            (0..num_segments)
                .map(|_| SegmentBuckets { hits: Vec::new() })
                .collect()
        };

        let small_primes = &self.base_primes[..self.small_prime_count];

        let segment_results: Vec<Vec<BufferedPrime>> = segment_ranges
            .par_iter()
            .zip(buckets.par_iter())
            .map(|(&(lo, hi), bucket)| {
                process_segment_bucketed(small_primes, bucket, lo, hi)
            })
            .collect();

        let total_len = segment_results.iter().map(Vec::len).sum();
        let mut merged: Vec<BufferedPrime> = Vec::with_capacity(total_len);
        let mut heap = BinaryHeap::new();

        for (segment_idx, segment) in segment_results.iter().enumerate() {
            if let Some(first) = segment.first() {
                heap.push(Reverse((first.norm, segment_idx, 0usize)));
            }
        }

        while let Some(Reverse((_, segment_idx, pos))) = heap.pop() {
            let entry = segment_results[segment_idx][pos];
            if let Some(prev) = merged.last() {
                debug_assert!(
                    entry.norm >= prev.norm,
                    "batch merge emitted norms out of order: {} then {}",
                    prev.norm,
                    entry.norm
                );
            }
            merged.push(entry);

            let next_pos = pos + 1;
            if let Some(next_entry) = segment_results[segment_idx].get(next_pos) {
                heap.push(Reverse((next_entry.norm, segment_idx, next_pos)));
            }
        }

        self.buffer = VecDeque::from(merged);

        self.next_segment_lo = segment_ranges
            .last()
            .map(|(_, hi)| *hi)
            .unwrap_or(self.next_segment_lo);
        if self.next_segment_lo > self.norm_bound {
            self.exhausted = true;
        }
    }

    fn next_buffered(&mut self) -> Option<BufferedPrime> {
        loop {
            if let Some(entry) = self.buffer.pop_front() {
                return Some(entry);
            }
            if self.exhausted {
                return None;
            }
            self.fill_next_batch();
        }
    }

    pub fn next(&mut self) -> Option<GaussianPrime> {
        self.next_buffered().map(|entry| entry.prime)
    }
}

impl Iterator for SegmentedPrimeStream {
    type Item = GaussianPrime;

    fn next(&mut self) -> Option<Self::Item> {
        SegmentedPrimeStream::next(self)
    }
}

#[inline]
fn to_i32(value: u64, label: &str) -> i32 {
    i32::try_from(value).unwrap_or_else(|_| panic!("{label}={value} does not fit in i32"))
}

#[inline]
fn isqrt(n: u64) -> u64 {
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
    let floor = isqrt(n);
    if (floor as u128) * (floor as u128) == n as u128 {
        floor
    } else {
        floor + 1
    }
}

fn simple_sieve(limit: u64) -> Vec<u64> {
    if limit < 2 {
        return Vec::new();
    }

    let n = limit as usize;
    let mut composite = vec![false; n + 1];
    composite[0] = true;
    composite[1] = true;

    let mut p = 2usize;
    while (p as u128) * (p as u128) <= limit as u128 {
        if !composite[p] {
            let mut m = p * p;
            while m <= n {
                composite[m] = true;
                m += p;
            }
        }
        p += 1;
    }

    let mut primes = Vec::new();
    for (v, &is_composite) in composite.iter().enumerate().skip(2) {
        if !is_composite {
            primes.push(v as u64);
        }
    }
    primes
}

/// Original sieve_range: iterates all base_primes. Used for small ranges (e.g. inert primes).
fn sieve_range(base_primes: &[u64], lo: u64, hi_exclusive: u64) -> Vec<u64> {
    if hi_exclusive <= lo || hi_exclusive <= 2 {
        return Vec::new();
    }

    let seg_lo = lo.max(2);
    if seg_lo >= hi_exclusive {
        return Vec::new();
    }

    let len = (hi_exclusive - seg_lo) as usize;
    let mut composite = vec![false; len];
    let seg_hi = hi_exclusive - 1;

    for &p in base_primes {
        let p_sq = (p as u128) * (p as u128);
        if p_sq > seg_hi as u128 {
            break;
        }

        let first = if p_sq >= seg_lo as u128 {
            p_sq as u64
        } else {
            let rem = seg_lo % p;
            if rem == 0 {
                seg_lo
            } else {
                seg_lo + (p - rem)
            }
        };

        let mut m = first;
        while m < hi_exclusive {
            composite[(m - seg_lo) as usize] = true;
            m += p;
        }
    }

    let mut primes = Vec::new();
    for (idx, &is_composite) in composite.iter().enumerate() {
        if !is_composite {
            primes.push(seg_lo + idx as u64);
        }
    }
    primes
}

/// Bucket-accelerated sieve with L1-cache-friendly sub-segmentation.
///
/// Two-level approach:
/// 1. Split the segment into L1-sized sub-segments (32KB each)
/// 2. For each sub-segment, iterate small primes and mark composites (all in L1 cache)
/// 3. After all sub-segments done, apply large prime bucket hits (sparse, few cache misses)
///
/// This is the standard primesieve optimization adapted for our bucket sieve.
fn sieve_range_bucketed(
    small_primes: &[u64],
    bucket: &SegmentBuckets,
    lo: u64,
    hi_exclusive: u64,
) -> Vec<u64> {
    if hi_exclusive <= lo || hi_exclusive <= 2 {
        return Vec::new();
    }

    let seg_lo = lo.max(2);
    if seg_lo >= hi_exclusive {
        return Vec::new();
    }

    let len = (hi_exclusive - seg_lo) as usize;
    let mut composite = vec![false; len];
    let seg_hi = hi_exclusive - 1;

    // Phase 1: L1-cache-friendly sub-segmented sieving with small primes.
    // Pre-compute starting offsets for all relevant small primes.
    // We track (prime, next_hit_global_offset) pairs and update across sub-segments.
    let mut prime_offsets: Vec<(usize, usize)> = Vec::new();
    for &p in small_primes {
        let p_sq = (p as u128) * (p as u128);
        if p_sq > seg_hi as u128 {
            break;
        }
        let p_us = p as usize;

        let first = if p_sq >= seg_lo as u128 {
            (p_sq as u64 - seg_lo) as usize
        } else {
            let rem = seg_lo % p;
            if rem == 0 {
                0
            } else {
                (p - rem) as usize
            }
        };

        prime_offsets.push((p_us, first));
    }

    // Process the composite array in L1-sized chunks.
    // For each chunk, iterate all small primes and mark composites within the chunk.
    // This keeps the working set (chunk of composite array) in L1 cache.
    let mut sub_lo = 0usize;
    while sub_lo < len {
        let sub_hi = (sub_lo + L1_SUBSEGMENT).min(len);

        for entry in prime_offsets.iter_mut() {
            let p = entry.0;
            let mut global_offset = entry.1;

            // Mark composites of this prime within [sub_lo, sub_hi)
            while global_offset < sub_hi {
                // Safety: global_offset < sub_hi <= len, so it's in bounds
                unsafe { *composite.get_unchecked_mut(global_offset) = true; }
                global_offset += p;
            }

            // Save the next hit position for the next sub-segment
            entry.1 = global_offset;
        }

        sub_lo = sub_hi;
    }

    // Phase 2: Apply pre-computed bucket hits from large primes.
    // These are sparse (large prime > segment_span, so at most 1 hit per segment).
    // No need for sub-segmentation — each entry touches at most 1-2 cache lines.
    for &(p, first_offset) in &bucket.hits {
        let mut offset = first_offset;
        let p_usize = p as usize;
        while offset < len {
            composite[offset] = true;
            offset += p_usize;
        }
    }

    let mut primes = Vec::new();
    for (idx, &is_composite) in composite.iter().enumerate() {
        if !is_composite {
            primes.push(seg_lo + idx as u64);
        }
    }
    primes
}

/// Process a segment using the bucket sieve for the split/ramified rational primes,
/// and the original sieve_range for the inert primes (which operate on a much smaller range).
fn process_segment_bucketed(
    small_primes: &[u64],
    bucket: &SegmentBuckets,
    lo: u64,
    hi_exclusive: u64,
) -> Vec<BufferedPrime> {
    if hi_exclusive <= lo {
        return Vec::new();
    }

    let mut out = Vec::new();

    // Split/ramified contributions: norm = p in [lo, hi_exclusive).
    // Use bucket sieve for the rational prime sieve.
    for p in sieve_range_bucketed(small_primes, bucket, lo, hi_exclusive) {
        if p == 2 {
            out.push(BufferedPrime {
                prime: GaussianPrime::new(1, 1),
                a: 1,
                b: 1,
                norm: 2,
            });
        } else if p % 4 == 1 {
            if let Some((a_u64, b_u64)) = cornacchia(p) {
                let a = to_i32(a_u64, "a");
                let b = to_i32(b_u64, "b");
                out.push(BufferedPrime {
                    prime: GaussianPrime::new(a, b),
                    a,
                    b,
                    norm: p,
                });
            }
        }
    }

    // Inert contributions: norm = p^2 in [lo, hi_exclusive).
    // The inert range is sqrt-scale, so it's much smaller — use original sieve_range
    // with small_primes (which is sufficient since inert_hi <= sqrt(hi_exclusive) <= sqrt(norm_bound)
    // and small_primes covers primes up to segment_span which is always >= sqrt(inert_hi)
    // for any reasonable parameters).
    let inert_lo = isqrt_ceil(lo.max(1)).max(3);
    let inert_hi = isqrt(hi_exclusive - 1);
    if inert_lo <= inert_hi {
        // For the inert sieve, we need ALL base primes up to sqrt(inert_hi).
        // small_primes covers up to segment_span. inert_hi <= sqrt(norm_bound).
        // At sqrt(36) scale: inert_hi ~ sqrt(segment_span + norm) ~ sqrt(1e15) ~ 3.2e7.
        // segment_span = 1M. So small_primes (up to 1M) may NOT be enough for inert sieve.
        // However, the inert range [inert_lo, inert_hi] is small (range ~ sqrt(segment_span)),
        // so we need primes up to sqrt(inert_hi) which is ~ sqrt(sqrt(norm_bound)) ~ 4th root of norm_bound.
        // At norm 1e15: 4th root ~ 31623. segment_span = 1M >> 31623, so small_primes suffice.
        for p in sieve_range(small_primes, inert_lo, inert_hi.saturating_add(1)) {
            if p % 4 == 3 {
                let norm = (p as u128) * (p as u128);
                if norm >= lo as u128 && norm < hi_exclusive as u128 {
                    let a = to_i32(p, "p");
                    out.push(BufferedPrime {
                        prime: GaussianPrime::new(a, 0),
                        a,
                        b: 0,
                        norm: norm as u64,
                    });
                }
            }
        }
    }

    out.sort_unstable_by_key(|entry| (entry.norm, entry.a, entry.b));
    out
}

/// Original process_segment using full base_primes (kept for tests).
#[cfg(test)]
fn process_segment(base_primes: &[u64], lo: u64, hi_exclusive: u64) -> Vec<BufferedPrime> {
    if hi_exclusive <= lo {
        return Vec::new();
    }

    let mut out = Vec::new();

    // Split/ramified contributions: norm = p in [lo, hi_exclusive).
    for p in sieve_range(base_primes, lo, hi_exclusive) {
        if p == 2 {
            out.push(BufferedPrime {
                prime: GaussianPrime::new(1, 1),
                a: 1,
                b: 1,
                norm: 2,
            });
        } else if p % 4 == 1 {
            if let Some((a_u64, b_u64)) = cornacchia(p) {
                let a = to_i32(a_u64, "a");
                let b = to_i32(b_u64, "b");
                out.push(BufferedPrime {
                    prime: GaussianPrime::new(a, b),
                    a,
                    b,
                    norm: p,
                });
            }
        }
    }

    // Inert contributions: norm = p^2 in [lo, hi_exclusive).
    let inert_lo = isqrt_ceil(lo.max(1)).max(3);
    let inert_hi = isqrt(hi_exclusive - 1);
    if inert_lo <= inert_hi {
        for p in sieve_range(base_primes, inert_lo, inert_hi.saturating_add(1)) {
            if p % 4 == 3 {
                let norm = (p as u128) * (p as u128);
                if norm >= lo as u128 && norm < hi_exclusive as u128 {
                    let a = to_i32(p, "p");
                    out.push(BufferedPrime {
                        prime: GaussianPrime::new(a, 0),
                        a,
                        b: 0,
                        norm: norm as u64,
                    });
                }
            }
        }
    }

    out.sort_unstable_by_key(|entry| (entry.norm, entry.a, entry.b));
    out
}

#[cfg(test)]
mod tests {
    use super::{isqrt, process_segment, simple_sieve, SegmentedPrimeStream};

    #[test]
    fn base_primes_match_expected_count() {
        let stream = SegmentedPrimeStream::new(1_000_000, 36);
        assert_eq!(stream.base_primes.len(), 168);
    }

    #[test]
    fn first_twenty_gaussian_primes_are_expected() {
        let mut stream = SegmentedPrimeStream::new_with_segment_span(2_000, 36, 64);
        let mut first_20 = Vec::new();

        for _ in 0..20 {
            let entry = stream.next_buffered().expect("expected at least 20 primes");
            first_20.push((entry.a, entry.b, entry.norm));
        }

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
            (6, 5, 61),
            (8, 3, 73),
            (8, 5, 89),
            (9, 4, 97),
            (10, 1, 101),
            (10, 3, 109),
            (8, 7, 113),
            (11, 0, 121),
            (11, 4, 137),
            (10, 7, 149),
        ];
        assert_eq!(first_20, expected);
    }

    #[test]
    fn prime_count_norm_1m_matches_reference() {
        let mut stream = SegmentedPrimeStream::new(1_000_000, 36);
        let mut count = 0usize;
        while stream.next().is_some() {
            count += 1;
        }
        assert_eq!(count, 39_263);
    }

    #[test]
    fn first_10000_primes_are_non_decreasing_by_norm() {
        let mut stream = SegmentedPrimeStream::new(500_000, 36);
        let mut prev_norm = 0u64;
        for _ in 0..10_000 {
            let entry = stream
                .next_buffered()
                .expect("expected at least 10k primes");
            assert!(entry.norm >= prev_norm, "norms are not non-decreasing");
            prev_norm = entry.norm;
        }
    }

    #[test]
    fn no_prime_exceeds_bound() {
        let bound = 123_456u64;
        let mut stream = SegmentedPrimeStream::new(bound, 36);

        while let Some(entry) = stream.next_buffered() {
            assert!(
                entry.norm <= bound,
                "found norm {} above bound {}",
                entry.norm,
                bound
            );
        }
    }

    #[test]
    fn parallel_batch_matches_sequential_segment_processing() {
        let bound = 200_000u64;
        let segment_span = 1_024u64;

        let mut parallel_stream =
            SegmentedPrimeStream::new_with_segment_span(bound, 36, segment_span);
        let mut parallel = Vec::new();
        while let Some(entry) = parallel_stream.next_buffered() {
            parallel.push((entry.a, entry.b, entry.norm));
        }

        let base_primes = simple_sieve(isqrt(bound));
        let mut sequential = Vec::new();
        let mut segment_lo = 0u64;
        while segment_lo <= bound {
            let segment_hi_exclusive = segment_lo
                .saturating_add(segment_span)
                .min(bound.saturating_add(1));
            if segment_hi_exclusive <= segment_lo {
                break;
            }
            sequential.extend(
                process_segment(&base_primes, segment_lo, segment_hi_exclusive)
                    .into_iter()
                    .map(|entry| (entry.a, entry.b, entry.norm)),
            );
            segment_lo = segment_hi_exclusive;
        }

        assert_eq!(parallel, sequential);
    }
}
