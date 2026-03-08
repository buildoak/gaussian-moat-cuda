use clap::{Parser, ValueEnum};
use gaussian_moat_solver::runner::{lower_bound_probe, upper_bound_probe, ProbeResult};
use gaussian_moat_solver::strip_runner::{StripResult, StripRunner};

#[derive(Debug, Clone, Copy, PartialEq, Eq, ValueEnum)]
enum Mode {
    Strip,
    #[value(name = "norm-stream")]
    NormStream,
    Auto,
}

#[derive(Debug, Parser)]
#[command(author, version, about)]
struct Args {
    #[arg(long = "k-squared")]
    k_squared: u64,
    #[arg(long, value_enum, default_value_t = Mode::Auto)]
    mode: Mode,
    #[arg(long = "start-distance")]
    start_distance: Option<u64>,
    #[arg(long = "norm-bound", default_value_t = 0)]
    norm_bound: u64,
    #[arg(long)]
    verbose: bool,
}

fn main() {
    let args = Args::parse();

    let mode = match args.mode {
        Mode::Auto => {
            if args.k_squared > 20 {
                Mode::Strip
            } else {
                Mode::NormStream
            }
        }
        fixed => fixed,
    };

    match mode {
        Mode::Strip => {
            let step_size = (args.k_squared as f64).sqrt() + 0.001;
            let mut runner = StripRunner::new(step_size, args.verbose);
            let result = runner.run();
            print_strip_summary(&result);
        }
        Mode::NormStream => {
            let result = if let Some(start_distance) = args.start_distance {
                upper_bound_probe(args.k_squared, start_distance, args.norm_bound)
            } else {
                lower_bound_probe(args.k_squared, args.norm_bound)
            };
            print_summary(&result);
        }
        Mode::Auto => unreachable!("auto mode is resolved above"),
    }
}

fn print_summary(result: &ProbeResult) {
    println!("=== Probe Result ===");
    println!(
        "farthest point: ({}, {})",
        result.farthest_a, result.farthest_b
    );
    println!("farthest distance: {:.6}", result.farthest_distance);
    println!("origin component size: {}", result.component_size);
    println!("primes processed: {}", result.primes_processed);
    println!("elapsed: {:.3}s", result.elapsed.as_secs_f64());
}

fn print_strip_summary(result: &StripResult) {
    println!("=== Strip Result ===");
    println!("origin component size: {}", result.component_size);
    println!("farthest x: {}", result.farthest_x);
    println!("strips processed: {}", result.strips_processed);
    println!("elapsed: {:.3}s", result.elapsed.as_secs_f64());
}
