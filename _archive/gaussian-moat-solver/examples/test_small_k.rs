use gaussian_moat_solver::connectivity::fullplane_band::FullPlaneBandProcessor;
use gaussian_moat_solver::sieve::prime_stream::SegmentedPrimeStream;

fn main() {
    // k^2 = 4 means k=2. At this small step size, 1+i can only reach
    // (2,1) (distance sqrt(2) < 2). Then from (2,1), can we reach (3,2)?
    // distance = sqrt(1+1) = sqrt(2) < 2, yes. So the component should
    // grow but eventually stop.
    //
    // Actually k^2=4 is not supported by get_offsets. Let's test at k^2=20
    // with a much smaller norm bound and see if the component growth matches expectations.
    
    for &k_squared in &[20u64, 26, 36] {
        let norm_bound = 1_000_000u64;
        let mut stream = SegmentedPrimeStream::new(norm_bound, k_squared);
        let mut processor = FullPlaneBandProcessor::new_lower_bound(k_squared);
        let mut count = 0u64;
        
        loop {
            match stream.next() {
                Some(prime) => {
                    count += 1;
                    if let Some(result) = processor.process_prime(&prime) {
                        println!("k^2={}: MOAT at prime #{}, max_dist={:.1}", 
                            k_squared, count, result.max_distance_reached);
                        break;
                    }
                }
                None => {
                    let stats = processor.stats();
                    println!("k^2={}: NO MOAT, primes={}, origin_max_norm={}, max_dist={:.1}",
                        k_squared, count, stats.max_norm_in_origin, (stats.max_norm_in_origin as f64).sqrt());
                    break;
                }
            }
        }
    }
}
