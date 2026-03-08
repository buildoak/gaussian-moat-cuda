use clap::Parser;
use gaussian_moat_solver::connectivity::octant_band::OctantBandProcessor;
use gaussian_moat_solver::sieve::prime_stream::SegmentedPrimeStream;
use std::time::Instant;

#[derive(Parser)]
struct Args {
    #[arg(long, default_value_t = 36)]
    k_squared: u64,

    #[arg(long, default_value_t = 2_000_000)]
    norm_bound: u64,
}

fn main() {
    let args = Args::parse();

    println!("=== Octant Band Processor (lower-bound sweep) ===");
    println!("k^2 = {}, norm_bound = {}", args.k_squared, args.norm_bound);

    let start = Instant::now();
    let mut processor = OctantBandProcessor::new_lower_bound(args.k_squared);
    let mut stream = SegmentedPrimeStream::new(args.norm_bound, args.k_squared);

    let mut primes_processed = 0u64;
    let mut moat_found = false;
    let mut last_log_time = Instant::now();

    while let Some(prime) = stream.next() {
        primes_processed += 1;

        if let Some(result) = processor.process_prime(&prime) {
            moat_found = true;
            let elapsed = start.elapsed().as_secs_f64();
            println!("\nMoat found!");
            println!("Farthest distance: {:.3}", result.max_distance_reached);
            println!("Max norm reached: {}", result.max_norm_reached);
            println!("Component size: {}", result.component_size);
            println!("Primes processed: {}", primes_processed);
            println!("Elapsed: {:.3}s", elapsed);
            if elapsed > 0.0 {
                println!("Throughput: {:.1}M primes/sec", primes_processed as f64 / elapsed / 1e6);
            }
            return;
        }

        if last_log_time.elapsed().as_secs() >= 5 {
            let stats = processor.stats();
            let elapsed = start.elapsed().as_secs_f64();
            eprintln!(
                "[progress] {:.1}M primes, norm={}, band={}, origin_size={}, origin_max_norm={}, {:.1}s, {:.1}M/s",
                primes_processed as f64 / 1e6,
                prime.norm,
                stats.band_size,
                stats.origin_component_size,
                stats.max_norm_in_origin,
                elapsed,
                primes_processed as f64 / elapsed / 1e6
            );
            last_log_time = Instant::now();
        }
    }

    let elapsed = start.elapsed().as_secs_f64();
    let stats = processor.stats();

    if !moat_found {
        println!("\nNo moat found within norm bound.");
        println!("Origin component size: {}", stats.origin_component_size);
        println!("Max norm in origin: {}", stats.max_norm_in_origin);
    }
    println!("Total primes processed: {}", primes_processed);
    println!("Elapsed: {:.3}s", elapsed);
    if elapsed > 0.0 {
        println!("Throughput: {:.1}M primes/sec", primes_processed as f64 / elapsed / 1e6);
    }
}
