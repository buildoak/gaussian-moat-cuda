/// Debug why upper-bound origin component stops growing prematurely
use gaussian_moat_solver::connectivity::band_processor::BandProcessor;
use gaussian_moat_solver::sieve::prime_stream::SegmentedPrimeStream;
use gaussian_moat_solver::math::gaussian::GaussianPrime;
use std::time::Instant;

fn main() {
    let k_squared = 26u64;
    let k = (k_squared as f64).sqrt();
    let boundary_distance = 100u64; // Small D for debugging
    let boundary_distance_sq = boundary_distance * boundary_distance;
    
    let search_radius = 200u64;
    let safe_start = boundary_distance.saturating_sub(k.ceil() as u64 + 1);
    let norm_start = safe_start * safe_start;
    let norm_end = (boundary_distance + search_radius) * (boundary_distance + search_radius);

    eprintln!("D={}, k={:.3}, norm_start={}, norm_end={}", boundary_distance, k, norm_start, norm_end);
    
    let mut processor = BandProcessor::new_upper_bound(k_squared, boundary_distance);
    let mut stream = SegmentedPrimeStream::new_with_start(norm_start, norm_end, k_squared);
    
    let mut count = 0u64;
    let mut last_origin_max = 0u64;
    
    loop {
        match stream.next() {
            Some(prime) => {
                count += 1;
                let dist = (prime.norm as f64).sqrt();
                let in_virtual = prime.norm <= boundary_distance_sq;
                
                let result = processor.process_prime(&prime);
                let stats = processor.stats();
                let new_max = stats.max_norm_in_origin;
                
                if new_max != last_origin_max || in_virtual || dist < (boundary_distance as f64 + 20.0) {
                    let origin_dist = (new_max as f64).sqrt();
                    let grew = if new_max > last_origin_max { "GREW" } else { "    " };
                    eprintln!(
                        "[{}] prime ({},{}) norm={} dist={:.1} virtual={} origin_max_dist={:.1} band={}",
                        grew, prime.a, prime.b, prime.norm, dist, in_virtual, origin_dist, stats.band_size
                    );
                    last_origin_max = new_max;
                }
                
                if let Some(moat) = result {
                    eprintln!("MOAT at distance {:.1}", moat.max_distance_reached);
                    break;
                }
            }
            None => {
                eprintln!("Stream exhausted");
                break;
            }
        }
    }
    
    let stats = processor.stats();
    eprintln!("Final: primes={}, origin_max_norm={}, origin_dist={:.1}", 
        stats.primes_processed, stats.max_norm_in_origin, (stats.max_norm_in_origin as f64).sqrt());
}
