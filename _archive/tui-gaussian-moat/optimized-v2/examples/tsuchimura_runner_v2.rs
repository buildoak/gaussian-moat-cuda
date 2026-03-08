use clap::Parser;
use std::time::Instant;
use tui_gaussian_moat_optimized::compute::prime_stream::GaussianPrime;
use tui_gaussian_moat_optimized::compute::prime_stream_parallel::SegmentedPrimeStream;
use tui_gaussian_moat_optimized::compute::tsuchimura_bfs::TsuchimuraResult;
use tui_gaussian_moat_optimized::compute::tsuchimura_bfs_v2::TsuchimuraBfsV2;

#[derive(Parser, Debug)]
#[command(name = "tsuchimura_runner_v2")]
#[command(about = "Run Tsuchimura's Gaussian moat algorithm (v2 spatial grid + streaming sieve)")]
struct Args {
    #[arg(long)]
    step_size: f64,

    #[arg(long)]
    norm_bound: Option<u64>,

    #[arg(long)]
    upper_bound_start: Option<u64>,

    /// Norm-range width per sieve segment (default: 100M).
    /// Larger segments use more memory but may be faster.
    #[arg(long, default_value_t = 100_000_000)]
    segment_size: u64,

    #[arg(long, default_value_t = false)]
    verbose: bool,

    #[arg(long, default_value_t = false)]
    benchmark: bool,

    /// Open-ended mode: no norm bound, run until BFS traps the origin component.
    #[arg(long, default_value_t = false)]
    open_ended: bool,
}

#[derive(Clone, Copy, Debug)]
struct RunStats {
    step_size: f64,
    norm_bound: Option<u64>,
    result: TsuchimuraResult,
    total_time: f64,
}

fn norm_bound_heuristic(step_size: f64) -> u64 {
    let k_sq = (step_size * step_size).round() as u64;
    match k_sq {
        0..=2 => 200,
        3..=4 => 3_000,
        5..=8 => 15_000,
        9..=10 => 2_000_000,
        11..=16 => 30_000_000,
        17..=18 => 200_000_000,
        19..=20 => 20_000_000_000,
        21..=26 => 2_000_000_000_000,
        27..=36 => 2_000_000_000_000,
        _ => 10_000_000_000_000,
    }
}

fn run_single(
    step_size: f64,
    norm_bound: Option<u64>,
    upper_bound_start: Option<u64>,
    segment_size: u64,
    verbose: bool,
) -> RunStats {
    let total_start = Instant::now();
    let mut bfs = TsuchimuraBfsV2::new(step_size);

    if let Some(ub_norm) = upper_bound_start {
        // Upper-bound variant: initialize band, then stream forward.
        let d_distance = (ub_norm as f64).sqrt();
        let band_lower_distance = (d_distance - step_size).max(0.0);
        let band_lower_norm = (band_lower_distance * band_lower_distance) as u64;

        println!(
            "[upper-bound] Generating band primes: norm [{}, {}]",
            band_lower_norm, ub_norm
        );
        println!(
            "[upper-bound] Band distance: [{:.1}, {:.1}]",
            band_lower_distance, d_distance
        );

        // Collect band primes.
        let band_stream = SegmentedPrimeStream::new_band(band_lower_norm, ub_norm);
        let band_primes: Vec<GaussianPrime> = band_stream
            .map(|(a, b, norm)| GaussianPrime { a, b, norm })
            .collect();
        println!("[upper-bound] Band primes loaded: {}", band_primes.len());

        bfs.init_upper_bound(band_primes);

        let init_result = bfs.current_result();
        println!(
            "[upper-bound] After init: component_size={}, farthest_distance={:.1}",
            init_result.origin_component_size, init_result.farthest_distance
        );

        // Stream forward from the initialization upper bound.
        let forward_stream = SegmentedPrimeStream::open_ended_from(ub_norm.saturating_add(1));
        let mut count = init_result.processed_primes;
        let bfs_start = Instant::now();

        for prime in forward_stream {
            if bfs.process_prime(prime) {
                break;
            }
            count += 1;
            if verbose && count % 1_000_000 == 0 {
                let snapshot = bfs.current_result();
                let elapsed = bfs_start.elapsed().as_secs_f64();
                let rate = if elapsed > 0.0 {
                    count as f64 / elapsed
                } else {
                    0.0
                };
                let current_dist = (snapshot.last_norm as f64).sqrt();
                println!(
                    "[progress] {} primes, norm={}, dist={:.1}, farthest={:.1}, elapsed={:.1}s, {:.0} primes/sec",
                    count,
                    snapshot.last_norm,
                    current_dist,
                    snapshot.farthest_distance,
                    elapsed,
                    rate
                );
            }
        }

        let result = bfs.current_result();
        let total_time = total_start.elapsed().as_secs_f64();
        return RunStats {
            step_size,
            norm_bound,
            result,
            total_time,
        };
    }

    // Normal mode (from origin).
    let prime_stream: SegmentedPrimeStream = match norm_bound {
        Some(bound) => SegmentedPrimeStream::new_with_segment_size(bound, segment_size),
        None => SegmentedPrimeStream::open_ended_with_segment_size(segment_size),
    };

    let mut count = 0usize;
    let bfs_start = Instant::now();
    for prime in prime_stream {
        if bfs.process_prime(prime) {
            break;
        }
        count += 1;
        if verbose && count % 1_000_000 == 0 {
            let snapshot = bfs.current_result();
            let elapsed = bfs_start.elapsed().as_secs_f64();
            let rate = if elapsed > 0.0 {
                count as f64 / elapsed
            } else {
                0.0
            };
            println!(
                "[progress] {} primes, norm={}, elapsed={:.1}s, {:.0} primes/sec",
                count, snapshot.last_norm, elapsed, rate
            );
        }
    }

    let result = bfs.current_result();
    let total_time = total_start.elapsed().as_secs_f64();
    RunStats {
        step_size,
        norm_bound,
        result,
        total_time,
    }
}

fn print_header(step_size: f64, norm_bound: Option<u64>, upper_bound_start: Option<u64>) {
    println!("=== Tsuchimura Gaussian Moat Algorithm v2 (streaming) ===");
    println!("step_size (k) = {:.6}", step_size);
    println!("k^2 = {:.6}", step_size * step_size);
    match norm_bound {
        Some(b) => println!("norm_bound = {}", b),
        None => println!("norm_bound = open-ended (until BFS traps)"),
    }
    if let Some(ub) = upper_bound_start {
        println!("upper_bound_start = {}", ub);
    }
    println!();
}

fn print_stats(stats: &RunStats) {
    println!("=== Results ===");
    println!("trapped = {}", stats.result.trapped);
    println!("component_size = {}", stats.result.origin_component_size);
    println!(
        "farthest_point = {}+{}i",
        stats.result.farthest_point.0, stats.result.farthest_point.1
    );
    println!("farthest_distance = {:.3}", stats.result.farthest_distance);
    println!("primes_processed = {}", stats.result.processed_primes);
    match stats.norm_bound {
        Some(b) => println!("norm_bound = {}", b),
        None => println!("norm_bound = open-ended"),
    }
    println!();

    let rate = if stats.total_time > 0.0 {
        stats.result.processed_primes as f64 / stats.total_time
    } else {
        0.0
    };
    println!("=== Timing ===");
    println!("total_time = {:.3}s", stats.total_time);
    println!("primes/sec = {:.0}", rate);
}

fn run_benchmark(segment_size: u64, verbose: bool) {
    let cases = [2_u64, 4, 8, 10];
    let mut rows = Vec::new();

    for k_sq in cases {
        let step_size = (k_sq as f64).sqrt();
        let norm_bound = norm_bound_heuristic(step_size);
        let stats = run_single(step_size, Some(norm_bound), None, segment_size, verbose);
        rows.push((k_sq, stats));
    }

    println!("| k^2 | k      | Component | Farthest | Primes | Time(s) | Rate    |");
    println!("| --- | ------ | --------- | -------- | ------ | ------- | ------- |");
    for (k_sq, stats) in rows {
        let rate = if stats.total_time > 0.0 {
            stats.result.processed_primes as f64 / stats.total_time
        } else {
            0.0
        };
        println!(
            "| {} | {:.6} | {} | {:.3} | {} | {:.3} | {:.0} |",
            k_sq,
            stats.step_size,
            stats.result.origin_component_size,
            stats.result.farthest_distance,
            stats.result.processed_primes,
            stats.total_time,
            rate
        );
    }
}

fn main() {
    let args = Args::parse();

    if args.benchmark {
        run_benchmark(args.segment_size, args.verbose);
        return;
    }

    let norm_bound = if args.open_ended {
        None
    } else {
        Some(
            args.norm_bound
                .unwrap_or_else(|| norm_bound_heuristic(args.step_size)),
        )
    };

    print_header(args.step_size, norm_bound, args.upper_bound_start);
    let stats = run_single(
        args.step_size,
        norm_bound,
        args.upper_bound_start,
        args.segment_size,
        args.verbose,
    );
    print_stats(&stats);
}
