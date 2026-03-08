use std::io::{BufWriter, ErrorKind, Write};
use std::time::Instant;

use clap::Parser;
use gaussian_moat_solver::sieve::prime_stream::SegmentedPrimeStream;

const PROGRESS_INTERVAL: u64 = 10_000_000;

#[derive(Debug, Parser)]
#[command(
    name = "export_primes",
    about = "Export Gaussian primes from the first octant as text lines"
)]
struct Args {
    /// Maximum norm to export
    #[arg(long)]
    norm_bound: u64,

    /// Segment step size squared
    #[arg(long, default_value_t = 36)]
    k_squared: u64,

    /// Skip primes below this norm
    #[arg(long, default_value_t = 0)]
    min_norm: u64,
}

fn throughput(count: u64, elapsed_secs: f64) -> f64 {
    if elapsed_secs > 0.0 {
        count as f64 / elapsed_secs
    } else {
        0.0
    }
}

fn main() {
    let args = Args::parse();
    let start = Instant::now();

    let stream = if args.min_norm == 0 {
        SegmentedPrimeStream::new(args.norm_bound, args.k_squared)
    } else {
        SegmentedPrimeStream::new_with_start(args.min_norm, args.norm_bound, args.k_squared)
    };

    let stdout = std::io::stdout();
    let mut writer = BufWriter::new(stdout.lock());

    let mut count: u64 = 0;
    let mut next_progress = PROGRESS_INTERVAL;

    for p in stream {
        if let Err(err) = writeln!(writer, "{} {} {}", p.a, p.b, p.norm) {
            if err.kind() == ErrorKind::BrokenPipe {
                std::process::exit(0);
            }
            eprintln!("failed to write output: {err}");
            std::process::exit(1);
        }

        count += 1;
        if count >= next_progress {
            let elapsed = start.elapsed().as_secs_f64();
            eprintln!(
                "progress: exported={} elapsed={:.3}s throughput={:.2} primes/sec",
                count,
                elapsed,
                throughput(count, elapsed)
            );
            next_progress += PROGRESS_INTERVAL;
        }
    }

    if let Err(err) = writer.flush() {
        if err.kind() == ErrorKind::BrokenPipe {
            std::process::exit(0);
        }
        eprintln!("failed to flush output: {err}");
        std::process::exit(1);
    }

    let elapsed = start.elapsed().as_secs_f64();
    eprintln!("total primes exported: {count}");
    eprintln!("elapsed time: {:.3}s", elapsed);
    eprintln!(
        "throughput: {:.2} primes/sec",
        throughput(count, elapsed)
    );
}
