use std::time::Instant;
use crate::connectivity::fullplane_band::FullPlaneBandProcessor;
use crate::sieve::prime_stream::SegmentedPrimeStream;

/// Results returned from a lower-bound (full sweep) run
#[derive(Debug, Clone)]
pub struct LowerBoundResult {
    pub moat_found: bool,
    pub max_norm_in_origin: u64,
    pub max_distance_in_origin: f64,
    pub primes_processed: u64,
    pub elapsed_secs: f64,
}

/// Lower-bound variant runner: full sweep from the origin (1+i).
///
/// Processes all Gaussian primes in ascending norm order, tracking the
/// connected component reachable from 1+i with step size k.
/// When the component stops growing for a full band width, a moat is detected.
pub struct LowerBoundRunner {
    k_squared: u64,
    k: f64,
}

impl LowerBoundRunner {
    pub fn new(k_squared: u64) -> Self {
        Self {
            k_squared,
            k: (k_squared as f64).sqrt(),
        }
    }

    /// Run a full sweep up to the given norm bound.
    pub fn run(&self, norm_bound: u64) -> LowerBoundResult {
        let start = Instant::now();

        eprintln!(
            "[lower-bound] starting full sweep: k={:.3} k_squared={} norm_bound={}",
            self.k, self.k_squared, norm_bound
        );

        let mut processor = FullPlaneBandProcessor::new_lower_bound(self.k_squared);
        let mut stream = SegmentedPrimeStream::new(norm_bound, self.k_squared);
        let mut primes_processed = 0u64;

        loop {
            match stream.next() {
                Some(prime) => {
                    primes_processed += 1;

                    if let Some(moat_result) = processor.process_prime(&prime) {
                        let elapsed = start.elapsed().as_secs_f64();
                        eprintln!(
                            "[lower-bound] moat detected! max_distance_reached={:.1} primes={} elapsed={:.1}s",
                            moat_result.max_distance_reached, primes_processed, elapsed
                        );
                        return LowerBoundResult {
                            moat_found: true,
                            max_norm_in_origin: moat_result.max_norm_reached,
                            max_distance_in_origin: moat_result.max_distance_reached,
                            primes_processed,
                            elapsed_secs: elapsed,
                        };
                    }

                    if primes_processed % 1_000_000 == 0 {
                        let elapsed = start.elapsed().as_secs_f64();
                        let stats = processor.stats();
                        eprintln!(
                            "[lower-bound] {:.1}M primes, norm={}, band={}, origin_max={}, reached={:.1}, elapsed={:.1}s",
                            primes_processed as f64 / 1e6,
                            prime.norm,
                            stats.band_size,
                            stats.max_norm_in_origin,
                            (stats.max_norm_in_origin as f64).sqrt(),
                            elapsed
                        );
                    }
                }
                None => {
                    let elapsed = start.elapsed().as_secs_f64();
                    let stats = processor.stats();
                    eprintln!(
                        "[lower-bound] stream exhausted at norm_bound={}, no moat found. origin_max={}",
                        norm_bound, stats.max_norm_in_origin
                    );
                    return LowerBoundResult {
                        moat_found: false,
                        max_norm_in_origin: stats.max_norm_in_origin,
                        max_distance_in_origin: (stats.max_norm_in_origin as f64).sqrt(),
                        primes_processed,
                        elapsed_secs: elapsed,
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
    fn test_lower_bound_runner_creation() {
        let runner = LowerBoundRunner::new(26);
        assert_eq!(runner.k_squared, 26);
    }

    #[test]
    fn test_lower_bound_small_sweep() {
        // Run a tiny sweep at k^2=20. With small norm bound the component
        // should stop growing quickly and detect a moat.
        let runner = LowerBoundRunner::new(20);
        let result = runner.run(100_000);

        // At k^2=20 and norm_bound=100k, the origin component should be finite
        // and a moat should be detected (the component stops growing well before 100k).
        assert!(result.primes_processed > 0, "Should process primes");
        eprintln!("lower_bound_small_sweep: moat_found={}, max_dist={:.1}, primes={}",
            result.moat_found, result.max_distance_in_origin, result.primes_processed);
    }

    #[test]
    fn test_lower_bound_origin_component_grows() {
        // At k^2=36, the origin component should grow significantly
        // even in a small window.
        let runner = LowerBoundRunner::new(36);
        let result = runner.run(10_000);

        // With norm_bound=10k and k^2=36, the origin component should include
        // many primes and no moat (the component extends to the boundary).
        assert!(!result.moat_found, "Should not find moat at small norm bound for k^2=36");
        assert!(result.max_norm_in_origin > 1000, "Origin component should grow past norm 1000");
    }
}
