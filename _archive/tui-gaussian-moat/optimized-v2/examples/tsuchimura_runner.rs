use clap::Parser;
use std::time::Instant;
use tui_gaussian_moat_optimized::compute::prime_stream::PrimeStream;
use tui_gaussian_moat_optimized::compute::tsuchimura_bfs::TsuchimuraBfs;

#[derive(Parser, Debug)]
#[command(name = "tsuchimura_runner")]
#[command(about = "Run Tsuchimura's Gaussian moat algorithm (METR 2004-13)")]
struct Args {
    /// Step size k (e.g., 1.415 for sqrt(2), 2.0 for sqrt(4), 2.83 for sqrt(8))
    #[arg(long)]
    step_size: f64,

    /// Norm bound for prime generation. If not specified, uses a heuristic.
    #[arg(long)]
    norm_bound: Option<u64>,

    /// For upper-bound variant: start norm (primes below assumed connected).
    #[arg(long)]
    upper_bound_start: Option<u64>,

    /// Print verbose progress
    #[arg(long, default_value_t = false)]
    verbose: bool,
}

fn main() {
    let args = Args::parse();
    let start = Instant::now();

    let norm_bound = args.norm_bound.unwrap_or_else(|| {
        let k_sq = (args.step_size * args.step_size).round() as u64;
        match k_sq {
            0..=2 => 200,
            3..=4 => 3_000,
            5..=8 => 15_000,
            9..=10 => 2_000_000,
            11..=16 => 30_000_000,
            17..=18 => 200_000_000,
            19..=20 => 20_000_000_000,
            _ => 100_000_000_000,
        }
    });

    println!("=== Tsuchimura Gaussian Moat Algorithm ===");
    println!("step_size (k) = {:.6}", args.step_size);
    println!("k^2 = {:.6}", args.step_size * args.step_size);
    println!("norm_bound = {}", norm_bound);
    if let Some(ub) = args.upper_bound_start {
        println!("upper_bound_start = {}", ub);
    }
    println!();

    let sieve_start = Instant::now();
    let prime_stream = if let Some(lower) = args.upper_bound_start {
        PrimeStream::new_band(lower, norm_bound)
    } else {
        PrimeStream::new(norm_bound)
    };
    if args.verbose {
        println!("Prime generation: {:.3}s", sieve_start.elapsed().as_secs_f64());
    }

    let mut bfs = TsuchimuraBfs::new(args.step_size);
    let result = bfs.process_stream(prime_stream);

    println!("=== Results ===");
    println!("Trapped: {}", result.trapped);
    println!(
        "Component size (first octant): {}",
        result.origin_component_size
    );
    println!(
        "Farthest point: {}+{}i",
        result.farthest_point.0, result.farthest_point.1
    );
    println!("Farthest distance: {:.3}", result.farthest_distance);
    println!("Primes processed: {}", result.processed_primes);
    println!("Total time: {:.3}s", start.elapsed().as_secs_f64());
}
