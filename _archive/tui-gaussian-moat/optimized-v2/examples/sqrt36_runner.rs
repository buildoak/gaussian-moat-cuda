use clap::Parser;
use tui_gaussian_moat_optimized::compute::ultimate_bfs::UltimateBfs;

#[derive(Parser, Debug)]
#[command(name = "sqrt36_runner")]
#[command(about = "Run UltimateBfs near sqrt(36) at multiple k values")]
struct Args {
    #[arg(long, default_value_t = 1_000_000_000_000u64)]
    norm_bound: u64,
}

fn main() {
    let args = Args::parse();

    let ks = [5.5, 5.8, 5.9, 5.95, 5.99, 6.0];
    let strip_height = 2000;
    let patience = 10;

    println!(
        "=== sqrt(36) sweep with UltimateBfs (norm_bound={}, strip_height={}, patience={}) ===",
        args.norm_bound, strip_height, patience
    );

    for &k in &ks {
        let result = UltimateBfs::new(args.norm_bound, strip_height, k, patience).run();
        println!(
            "k={:.3}: size={}, max_norm={}, trapped={}, skip_rate={:.1}%, elapsed={:.3}s",
            k,
            result.origin_component_size,
            result.max_norm_reached,
            result.trapped,
            result.skip_rate(),
            result.time_elapsed.as_secs_f64(),
        );
    }
}
