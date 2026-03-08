use clap::{Parser, Subcommand};
use crossterm::terminal::{disable_raw_mode, enable_raw_mode};
use std::path::PathBuf;
use std::time::Instant;

use tui_gaussian_moat::app::App;
use tui_gaussian_moat::compute::bfs_cpu::CpuBfs;
use tui_gaussian_moat::compute::driver::{run_pipeline, PipelineConfig};
use tui_gaussian_moat::compute::segmented_moat::SegmentedMoat;

#[derive(Debug, Parser)]
#[command(
    name = "tui-gaussian-moat",
    version,
    about = "Interactive Gaussian moat explorer"
)]
struct Cli {
    #[command(subcommand)]
    command: Option<Commands>,
}

#[derive(Debug, Subcommand)]
enum Commands {
    /// Sieve Gaussian primes up to a norm bound
    Sieve {
        #[arg(long)]
        norm_bound: u64,
        #[arg(long)]
        cache_dir: Option<PathBuf>,
    },
    /// Run BFS flood fill from origin
    Bfs {
        #[arg(long)]
        norm_bound: u64,
        #[arg(long)]
        step_size: f64,
        #[arg(long)]
        cache_dir: Option<PathBuf>,
    },
    /// Run segmented BFS flood fill from origin (memory-efficient)
    SegmentedBfs {
        #[arg(long)]
        norm_bound: u64,
        #[arg(long)]
        step_size: f64,
        #[arg(long, default_value_t = 1000)]
        strip_height: u64,
    },
    /// Launch the TUI (default)
    Tui {
        #[arg(long)]
        radius: Option<u32>,
    },
    /// Run zebengberg/Tsuchimura segmented moat search
    #[command(name = "Tsuchimura", visible_alias = "tsuchimura")]
    Tsuchimura {
        #[arg(long)]
        step_size: f64,
        #[arg(long, default_value_t = 1_000_000_000)]
        block_size: u64,
    },
}

fn run_tui(_radius: Option<u32>) -> Result<(), Box<dyn std::error::Error>> {
    enable_raw_mode()?;
    let _app = App::new();
    // TODO: Wire terminal backend, event loop, and render pipeline.
    disable_raw_mode()?;
    Ok(())
}

fn main() -> Result<(), Box<dyn std::error::Error>> {
    let cli = Cli::parse();

    match cli.command {
        Some(Commands::Sieve {
            norm_bound,
            cache_dir,
        }) => {
            let config = PipelineConfig {
                norm_bound,
                cache_dir,
            };

            let total_start = Instant::now();
            let result = run_pipeline(&config);
            let total_time = total_start.elapsed();

            println!("Pipeline complete");
            println!("norm_bound={norm_bound}");
            println!("rational_prime_count={}", result.rational_prime_count);
            println!("gaussian_prime_count={}", result.gaussian_prime_count);
            println!("sieve_time={:?}", result.sieve_time);
            println!("generate_time={:?}", result.generate_time);
            println!("total_time={:?}", total_time);
        }
        Some(Commands::Bfs {
            norm_bound,
            step_size,
            cache_dir,
        }) => {
            let config = PipelineConfig {
                norm_bound,
                cache_dir,
            };

            let pipeline_start = Instant::now();
            let pipeline = run_pipeline(&config);
            let pipeline_time = pipeline_start.elapsed();

            let bfs_start = Instant::now();
            let bfs = CpuBfs::flood_fill_octant(&pipeline.bitmap, step_size, norm_bound);
            let bfs_time = bfs_start.elapsed();

            println!("BFS complete (octant mode)");
            println!("norm_bound={norm_bound}");
            println!("step_size={step_size}");
            println!("rational_prime_count={}", pipeline.rational_prime_count);
            println!("gaussian_prime_count={}", pipeline.gaussian_prime_count);
            println!("pipeline_sieve_time={:?}", pipeline.sieve_time);
            println!("pipeline_generate_time={:?}", pipeline.generate_time);
            println!("pipeline_total_time={:?}", pipeline_time);
            println!("bfs_time={:?}", bfs_time);
            println!("bfs_trapped={}", bfs.trapped);
            println!("bfs_reachable_count={}", bfs.reachable_count);
            println!("bfs_max_norm_reached={}", bfs.max_norm_reached);
            println!("bfs_levels={}", bfs.levels);
            println!("bfs_frontier_samples={}", bfs.frontier_history.len());
        }
        Some(Commands::SegmentedBfs {
            norm_bound,
            step_size,
            strip_height,
        }) => {
            use tui_gaussian_moat::compute::bfs_segmented::SegmentedBfs;
            let bfs = SegmentedBfs::new(norm_bound, strip_height, step_size);
            let result = bfs.run();
            println!("Segmented BFS complete");
            println!("norm_bound={norm_bound}");
            println!("step_size={step_size}");
            println!("strip_height={strip_height}");
            println!("trapped={}", result.trapped);
            println!("origin_component_size={}", result.origin_component_size);
            println!("max_norm_reached={}", result.max_norm_reached);
            println!("strips_processed={}", result.strips_processed);
            println!("total_primes={}", result.total_primes);
            println!("time={:?}", result.time_elapsed);
        }
        Some(Commands::Tui { radius }) => {
            run_tui(radius)?;
        }
        Some(Commands::Tsuchimura {
            step_size,
            block_size,
        }) => {
            let mut moat = SegmentedMoat::new(step_size, true);
            moat.set_block_size(block_size);
            let result = moat.run();

            println!("Tsuchimura segmented moat complete");
            println!("step_size={step_size}");
            println!("block_size={block_size}");
            println!("trapped={}", result.trapped);
            println!("component_size={}", result.component_size);
            println!("farthest_real_part={}", result.farthest_real_part);
            println!("strips_processed={}", result.strips_processed);
            println!("time={:?}", result.time_elapsed);
        }
        None => {
            run_tui(None)?;
        }
    }

    Ok(())
}
