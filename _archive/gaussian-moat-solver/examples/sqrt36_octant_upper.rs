/// sqrt(36) upper-bound confirmation using OctantBandProcessor
///
/// Probes whether a moat exists starting from a given distance using the
/// fast octant-based connectivity engine (Morton-encoded spatial index,
/// deduplicated offsets, SoA union-find).
///
/// Virtual interior method: assumes all primes below start_distance are
/// connected. Any prime within step-distance k of the boundary joins the
/// origin component. If the origin component stops growing, moat detected.
use clap::Parser;
use gaussian_moat_solver::connectivity::octant_band::OctantBandProcessor;
use gaussian_moat_solver::sieve::prime_stream::SegmentedPrimeStream;
use std::time::Instant;

#[derive(Parser)]
#[command(about = "sqrt(36) upper-bound probe using OctantBandProcessor")]
struct Args {
    /// k^2 value (step size squared)
    #[arg(long, default_value_t = 36)]
    k_squared: u64,

    /// Starting distance for virtual interior (primes below this assumed connected)
    #[arg(long, default_value_t = 79_000_000)]
    start_distance: u64,

    /// Upper bound on norm to search (default ~6.5e15)
    #[arg(long, default_value_t = 6_500_000_000_000_000)]
    norm_bound: u64,
}

fn main() {
    let args = Args::parse();
    let k = (args.k_squared as f64).sqrt();
    let k_ceil = k.ceil() as u64;

    println!("=== sqrt({}) Upper-Bound Probe (Octant Processor) ===", args.k_squared);
    println!("k^2 = {}, k = {:.4}", args.k_squared, k);
    println!("start_distance = {} (~{:.1}M)", args.start_distance, args.start_distance as f64 / 1e6);
    println!("norm_bound = {:.3e}", args.norm_bound as f64);
    println!();

    // Compute norm range for the prime stream.
    // Start generating primes from (start_distance - k_ceil - 1)^2 to catch
    // primes in the overlap zone that might connect to the virtual interior.
    let safe_start = args.start_distance.saturating_sub(k_ceil + 1);
    let norm_start = (safe_start as u128 * safe_start as u128).min(u64::MAX as u128) as u64;

    // End norm: either norm_bound or (start_distance + large_radius)^2
    let norm_end = args.norm_bound;

    println!("norm_start = {:.3e} (distance {:.1}M)", norm_start as f64, (norm_start as f64).sqrt() / 1e6);
    println!("norm_end   = {:.3e} (distance {:.1}M)", norm_end as f64, (norm_end as f64).sqrt() / 1e6);
    println!();

    let start = Instant::now();

    // Create OctantBandProcessor with virtual interior at start_distance.
    // This seeds a virtual origin node and will force-join any prime with
    // norm < (start_distance + k)^2 to the origin component.
    let mut processor = OctantBandProcessor::new(args.k_squared, args.start_distance);

    // Create segmented prime stream starting at norm_start
    let mut stream = SegmentedPrimeStream::new_with_start(norm_start, norm_end, args.k_squared);

    let mut primes_processed = 0u64;
    let mut last_progress_time = Instant::now();

    println!("Starting probe...");
    println!();

    loop {
        match stream.next() {
            Some(prime) => {
                primes_processed += 1;

                if let Some(moat_result) = processor.process_prime(&prime) {
                    let elapsed = start.elapsed().as_secs_f64();
                    let stats = processor.stats();

                    println!();
                    println!("========================================");
                    println!("  MOAT DETECTED!");
                    println!("========================================");
                    println!("  Farthest distance:   {:.3}", moat_result.max_distance_reached);
                    println!("  Max norm reached:    {}", moat_result.max_norm_reached);
                    println!("  Component size:      {}", moat_result.component_size);
                    println!("  Primes processed:    {}", primes_processed);
                    println!("  Band size at detect: {}", stats.band_size);
                    println!("  Elapsed:             {:.1}s ({:.1} min)", elapsed, elapsed / 60.0);
                    if elapsed > 0.0 {
                        println!("  Throughput:          {:.3}M primes/sec", primes_processed as f64 / elapsed / 1e6);
                    }
                    println!("========================================");
                    return;
                }

                // Progress every 1M primes
                if primes_processed % 1_000_000 == 0 {
                    let elapsed = start.elapsed().as_secs_f64();
                    let stats = processor.stats();
                    let current_distance = (prime.norm as f64).sqrt();
                    let throughput = primes_processed as f64 / elapsed / 1e6;
                    let interval_elapsed = last_progress_time.elapsed().as_secs_f64();

                    eprintln!(
                        "[progress] {:.1}M primes | norm={:.3e} dist={:.1}M | band={} origin_size={} origin_max_norm={:.3e} | {:.1}s {:.3}M/s ({:.1}s interval)",
                        primes_processed as f64 / 1e6,
                        prime.norm as f64,
                        current_distance / 1e6,
                        stats.band_size,
                        stats.origin_component_size,
                        stats.max_norm_in_origin as f64,
                        elapsed,
                        throughput,
                        interval_elapsed,
                    );

                    last_progress_time = Instant::now();
                }
            }
            None => {
                // Stream exhausted - no moat found within norm_bound
                let elapsed = start.elapsed().as_secs_f64();
                let stats = processor.stats();

                println!();
                println!("========================================");
                println!("  NO MOAT FOUND");
                println!("========================================");
                println!("  Search completed without finding moat.");
                println!("  Origin component size: {}", stats.origin_component_size);
                println!("  Max norm in origin:    {}", stats.max_norm_in_origin);
                println!("  Max distance in origin: {:.3}", (stats.max_norm_in_origin as f64).sqrt());
                println!("  Primes processed:      {}", primes_processed);
                println!("  Band size at end:      {}", stats.band_size);
                println!("  Elapsed:               {:.1}s ({:.1} min)", elapsed, elapsed / 60.0);
                if elapsed > 0.0 {
                    println!("  Throughput:            {:.3}M primes/sec", primes_processed as f64 / elapsed / 1e6);
                }
                println!("========================================");
                return;
            }
        }
    }
}
