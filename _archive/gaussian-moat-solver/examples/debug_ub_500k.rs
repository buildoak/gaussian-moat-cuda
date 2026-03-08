use gaussian_moat_solver::connectivity::band_processor::BandProcessor;
use gaussian_moat_solver::sieve::prime_stream::SegmentedPrimeStream;

fn main() {
    let k_squared = 26u64;
    let k = (k_squared as f64).sqrt();
    let boundary_distance = 500_000u64;
    let boundary_distance_sq = (boundary_distance as u128 * boundary_distance as u128) as u64;
    let search_radius = 1000u64;
    
    let k_ceil = k.ceil() as u64;
    let safe_start = boundary_distance.saturating_sub(k_ceil + 1);
    let norm_start = (safe_start as u128 * safe_start as u128).min(u64::MAX as u128) as u64;
    let norm_end_dist = boundary_distance + search_radius;
    let norm_end = (norm_end_dist as u128 * norm_end_dist as u128).min(u64::MAX as u128) as u64;
    
    eprintln!("D={}, k={:.3}", boundary_distance, k);
    eprintln!("norm_start={} norm_end={}", norm_start, norm_end);
    eprintln!("boundary_distance_sq={}", boundary_distance_sq);
    
    let mut processor = BandProcessor::new_upper_bound(k_squared, boundary_distance);
    let mut stream = SegmentedPrimeStream::new_with_start(norm_start, norm_end, k_squared);
    
    let mut count = 0u64;
    let mut last_origin_max = 0u64;
    let mut in_virtual_count = 0u64;
    let mut past_virtual_connected = 0u64;
    let mut past_virtual_total = 0u64;
    
    loop {
        match stream.next() {
            Some(prime) => {
                count += 1;
                let dist = (prime.norm as f64).sqrt();
                let in_virtual = prime.norm <= boundary_distance_sq;
                if in_virtual { in_virtual_count += 1; }
                
                let result = processor.process_prime(&prime);
                let stats = processor.stats();
                let new_max = stats.max_norm_in_origin;
                
                if !in_virtual {
                    past_virtual_total += 1;
                    if new_max > last_origin_max {
                        past_virtual_connected += 1;
                    }
                }
                
                // Log around the transition point
                if dist > 499_995.0 && dist < 500_020.0 {
                    let origin_dist = (new_max as f64).sqrt();
                    let grew = if new_max > last_origin_max { "+" } else { " " };
                    let virt = if in_virtual { "V" } else { "." };
                    eprintln!("[{}{}] ({},{}) norm={} dist={:.2} origin_dist={:.2} band={}", 
                        grew, virt, prime.a, prime.b, prime.norm, dist, origin_dist, stats.band_size);
                }
                
                last_origin_max = new_max;
                
                if let Some(moat) = result {
                    eprintln!("\nMOAT at distance {:.1}", moat.max_distance_reached);
                    eprintln!("Virtual primes: {}", in_virtual_count);
                    eprintln!("Past-virtual primes: {} ({} connected to origin)", past_virtual_total, past_virtual_connected);
                    return;
                }
            }
            None => {
                let stats = processor.stats();
                eprintln!("\nStream exhausted at origin dist={:.1}", (stats.max_norm_in_origin as f64).sqrt());
                eprintln!("Virtual primes: {}", in_virtual_count);
                eprintln!("Past-virtual primes: {} ({} connected)", past_virtual_total, past_virtual_connected);
                return;
            }
        }
    }
}
