use std::time::Instant;
use crate::connectivity::octant_band::OctantBandProcessor;
use crate::connectivity::fullplane_band::FullPlaneBandProcessor;
use crate::sieve::prime_stream::SegmentedPrimeStream;


/// Results returned from an upper-bound probe
#[derive(Debug, Clone)]
pub struct ProbeResult {
    pub moat_found: bool,
    pub distance: u64,
    pub max_norm_reached: u64,
    pub primes_processed: u64,
    pub elapsed_secs: f64,
}

/// Upper-bound variant runner implementing the virtual interior method
pub struct UpperBoundRunner {
    k_squared: u64,
    k: f64,
}

impl UpperBoundRunner {
    /// Create a new upper-bound runner with the given k_squared value
    pub fn new(k_squared: u64) -> Self {
        Self {
            k_squared,
            k: (k_squared as f64).sqrt(),
        }
    }

    /// Probe whether a moat exists at or before the given distance
    ///
    /// Algorithm:
    /// 1. Create a 'virtual interior' - assume all primes up to distance D are connected
    /// 2. Generate primes starting from the overlap zone [D-k, D+search_radius]
    /// 3. Any prime within distance k of the virtual interior boundary joins the origin component
    /// 4. If the origin component stops growing (band moves past it by > k), moat exists at or before D
    pub fn probe(&self, distance: u64) -> ProbeResult {
        let k_ceil = self.k.ceil() as u64;
        // For small distances use tighter radius; for large use proportional
        let search_radius = if distance < 10_000 {
            (200 * k_ceil).max(distance)
        } else {
            (1000 * k_ceil).max(distance / 10)
        };
        self.probe_with_radius(distance, search_radius)
    }

    /// Probe with a custom search radius past the boundary distance
    pub fn probe_with_radius(&self, distance: u64, search_radius: u64) -> ProbeResult {
        let start = Instant::now();
        let k_ceil = self.k.ceil() as u64;

        eprintln!("[upper-bound] probing distance={} k={:.3} search_radius={}", distance, self.k, search_radius);

        // Overlap zone: generate primes from (distance - k_ceil - 1)^2
        // We need to start early enough to catch primes that might connect to the virtual interior
        let safe_start = distance.saturating_sub(k_ceil + 1);
        let norm_start = (safe_start as u128 * safe_start as u128).min(u64::MAX as u128) as u64;

        let norm_end_distance = distance.saturating_add(search_radius);
        let norm_end = if norm_end_distance < (1u64 << 31) {
            (norm_end_distance as u128 * norm_end_distance as u128).min(u64::MAX as u128) as u64
        } else {
            u64::MAX / 2 // Cap to avoid overflow
        };

        eprintln!(
            "[upper-bound] norm_range=[{}, {}] boundary_distance={}",
            norm_start, norm_end, distance
        );

        // Create a full-plane band processor in upper-bound mode
        let mut processor = FullPlaneBandProcessor::new(self.k_squared, distance);

        // Create prime stream starting directly at norm_start (skip all lower norms)
        let mut stream = SegmentedPrimeStream::new_with_start(norm_start, norm_end, self.k_squared);

        let mut primes_processed = 0u64;

        loop {
            match stream.next() {
                Some(prime) => {
                    primes_processed += 1;

                    // Process the prime through the band processor
                    if let Some(moat_result) = processor.process_prime(&prime) {
                        let elapsed = start.elapsed().as_secs_f64();

                        eprintln!(
                            "[upper-bound] moat detected! max_distance_reached={:.1} total_primes={}",
                            moat_result.max_distance_reached, moat_result.total_primes
                        );

                        return ProbeResult {
                            moat_found: true,
                            distance,
                            max_norm_reached: moat_result.max_norm_reached,
                            primes_processed,
                            elapsed_secs: elapsed,
                        };
                    }

                    // Progress logging for long-running probes
                    if primes_processed % 1_000_000 == 0 {
                        let elapsed = start.elapsed().as_secs_f64();
                        let stats = processor.stats();
                        eprintln!(
                            "[upper-bound] processed {:.1}M primes, current_norm={}, band_size={}, origin_max_norm={}, elapsed={:.1}s",
                            primes_processed as f64 / 1e6,
                            prime.norm,
                            stats.band_size,
                            stats.max_norm_in_origin,
                            elapsed
                        );
                    }
                }
                None => {
                    // Stream exhausted - no moat found within search radius
                    let elapsed = start.elapsed().as_secs_f64();

                    eprintln!(
                        "[upper-bound] search completed, no moat found within search radius"
                    );

                    return ProbeResult {
                        moat_found: false,
                        distance,
                        max_norm_reached: processor.stats().max_norm_in_origin,
                        primes_processed,
                        elapsed_secs: elapsed,
                    };
                }
            }
        }
    }

    /// Binary search to find the minimum distance where a moat exists
    ///
    /// Returns the distance D such that:
    /// - moat exists at distance D
    /// - no moat exists at distance D - epsilon (within precision)
    pub fn binary_search_moat(&self, min_distance: u64, max_distance: u64, precision: u64) -> Option<u64> {
        let mut lo = min_distance;
        let mut hi = max_distance;
        let mut last_moat_distance = None;

        eprintln!(
            "[binary-search] searching range [{}, {}] with precision {}",
            lo, hi, precision
        );

        while hi - lo > precision {
            let mid = lo + (hi - lo) / 2;

            eprintln!("[binary-search] probing mid={}", mid);
            let result = self.probe(mid);

            if result.moat_found {
                // Moat exists at or before mid, search lower half
                hi = mid;
                last_moat_distance = Some(mid);
                eprintln!("[binary-search] moat found, narrowing to [{}, {}]", lo, hi);
            } else {
                // No moat at mid, search upper half
                lo = mid + 1;
                eprintln!("[binary-search] no moat, narrowing to [{}, {}]", lo, hi);
            }
        }

        // Final verification
        if let Some(distance) = last_moat_distance {
            eprintln!("[binary-search] converged to distance={}", distance);
        } else {
            eprintln!("[binary-search] no moat found in range");
        }

        last_moat_distance
    }

    /// Find the moat distance by probing at D=0 with search radius extending to max_distance.
    /// This is the most reliable way to find the true moat: start from origin (virtual interior at D=0
    /// is trivially empty) and let the component grow until it stops.
    pub fn find_moat(&self, max_distance: u64) -> ProbeResult {
        // Probe with D=0 (or very small): virtual interior is trivially empty,
        // so this is equivalent to a full sweep from origin
        self.probe_with_radius(0, max_distance)
    }

    /// Find moat using the octant band processor (sorted spatial index).
    pub fn find_moat_octant(&self, max_distance: u64) -> ProbeResult {
        self.probe_with_radius_octant(0, max_distance)
    }

    /// Probe with a custom search radius past the boundary distance using octant processor.
    pub fn probe_with_radius_octant(&self, distance: u64, search_radius: u64) -> ProbeResult {
        let start = Instant::now();
        let k_ceil = self.k.ceil() as u64;

        let safe_start = distance.saturating_sub(k_ceil + 1);
        let norm_start = (safe_start as u128 * safe_start as u128).min(u64::MAX as u128) as u64;
        let norm_end_distance = distance.saturating_add(search_radius);
        let norm_end = if norm_end_distance < (1u64 << 31) {
            (norm_end_distance as u128 * norm_end_distance as u128).min(u64::MAX as u128) as u64
        } else {
            u64::MAX / 2
        };

        let mut processor = OctantBandProcessor::new(self.k_squared, distance);
        let mut stream = SegmentedPrimeStream::new_with_start(norm_start, norm_end, self.k_squared);
        let mut primes_processed = 0u64;

        loop {
            match stream.next() {
                Some(prime) => {
                    primes_processed += 1;
                    if let Some(moat_result) = processor.process_prime(&prime) {
                        return ProbeResult {
                            moat_found: true,
                            distance,
                            max_norm_reached: moat_result.max_norm_reached,
                            primes_processed,
                            elapsed_secs: start.elapsed().as_secs_f64(),
                        };
                    }
                    if primes_processed % 1_000_000 == 0 {
                        let stats = processor.stats();
                        eprintln!(
                            "[octant-ub] {:.1}M primes, norm={}, band={}, origin_norm={}, {:.1}s",
                            primes_processed as f64 / 1e6,
                            prime.norm,
                            stats.band_size,
                            stats.max_norm_in_origin,
                            start.elapsed().as_secs_f64()
                        );
                    }
                }
                None => {
                    return ProbeResult {
                        moat_found: false,
                        distance,
                        max_norm_reached: processor.stats().max_norm_in_origin,
                        primes_processed,
                        elapsed_secs: start.elapsed().as_secs_f64(),
                    };
                }
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_upper_bound_runner_creation() {
        let runner = UpperBoundRunner::new(26);
        assert_eq!(runner.k_squared, 26);
        assert!((runner.k - (26.0_f64).sqrt()).abs() < 1e-10);
    }

    #[test]
    fn test_probe_completes_without_panic() {
        // Use k=sqrt(26) ~ 5.1 with an explicit small radius.
        // probe_with_radius(10, 100) scans norm range ~0..12100: a few hundred
        // primes at most. Should complete in well under a second.
        let runner = UpperBoundRunner::new(26); // k ~ 5.1

        let result = runner.probe_with_radius(10, 100);

        assert!(result.elapsed_secs < 10.0, "Should complete within 10s, took {:.1}s", result.elapsed_secs);
        assert!(result.primes_processed > 0, "Should process some primes");
    }

    #[test]
    fn test_upper_bound_probe_small_distance() {
        // Use k=sqrt(20) ~ 4.47 with a small search window to keep test fast.
        let runner = UpperBoundRunner::new(20); // k ~ 4.47

        let result = runner.probe_with_radius(50, 200);

        assert!(result.elapsed_secs < 10.0, "Should complete within 10s, took {:.1}s", result.elapsed_secs);
        assert!(result.primes_processed > 0, "Should process some primes");
    }

    #[test]
    fn test_binary_search_sqrt20() {
        let runner = UpperBoundRunner::new(20); // k ~ 4.47

        // Search in a small window
        let result = runner.binary_search_moat(4000, 5000, 100);

        // At sqrt(20) the component is large; we may or may not find a moat
        // Just verify the search completes
        eprintln!("binary_search_sqrt20 result: {:?}", result);
    }
}
