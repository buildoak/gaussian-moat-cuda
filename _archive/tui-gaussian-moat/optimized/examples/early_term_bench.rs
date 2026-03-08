use tui_gaussian_moat_optimized::compute::early_term_bfs::EarlyTermBfs;
use std::time::Instant;

struct Scenario {
    k: f64,
    norm_bound: u64,
    strip_height: u64,
    patience: u32,
}

fn run_scenario(s: &Scenario) {
    let start = Instant::now();
    let result = EarlyTermBfs::new(s.norm_bound, s.strip_height, s.k, s.patience).run();
    let wall = start.elapsed();

    let saved = result.total_strips.saturating_sub(result.strips_processed);
    let savings_pct = if result.total_strips == 0 {
        0.0
    } else {
        (saved as f64) * 100.0 / (result.total_strips as f64)
    };
    let early = if result.early_terminated { "yes" } else { "no" };

    println!(
        "{:<7.3} | {:<11} | {:>6}/{:<6} | {:<10} | {:>7.1}% | {:<10} | {:<9} | {:<13} | {:.2}s",
        s.k,
        s.norm_bound,
        result.strips_processed,
        result.total_strips,
        saved,
        savings_pct,
        early,
        result.origin_component_size,
        result.max_norm_reached,
        wall.as_secs_f64()
    );
}

fn main() {
    let scenarios = [
        Scenario {
            k: 2.0,
            norm_bound: 1_000_000,
            strip_height: 50,
            patience: 5,
        },
        Scenario {
            k: 3.0,
            norm_bound: 10_000_000,
            strip_height: 100,
            patience: 5,
        },
        Scenario {
            k: 5.099,
            norm_bound: 100_000_000,
            strip_height: 200,
            patience: 5,
        },
    ];

    println!("Early Termination Benchmark");
    println!("===========================");
    println!(
        "k       | norm_bound  | strips        | saved      | savings% | early_term | comp_size | max_norm      | time"
    );

    for scenario in &scenarios {
        run_scenario(scenario);
    }
}
