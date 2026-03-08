use std::time::Instant;
use tui_gaussian_moat_optimized::compute::early_term_bfs::EarlyTermBfs;
use tui_gaussian_moat_optimized::compute::shift_and_bfs::ShiftAndBfs;

struct Scenario {
    label: &'static str,
    k: f64,
    norm_bound: u64,
    strip_height: u64,
    patience: u32,
}

fn run_scenario(s: &Scenario) {
    println!("\n--- {} ---", s.label);
    println!(
        "k={}, norm_bound={}, strip_height={}",
        s.k, s.norm_bound, s.strip_height
    );

    // Run oracle (EarlyTermBfs)
    let t0 = Instant::now();
    let oracle = EarlyTermBfs::new(s.norm_bound, s.strip_height, s.k, s.patience).run();
    let oracle_time = t0.elapsed();

    // Run shift-AND
    let t1 = Instant::now();
    let shift = ShiftAndBfs::new(s.norm_bound, s.strip_height, s.k, s.patience).run();
    let shift_time = t1.elapsed();

    let speedup = oracle_time.as_secs_f64() / shift_time.as_secs_f64();
    let match_ok = oracle.origin_component_size == shift.origin_component_size
        && oracle.max_norm_reached == shift.max_norm_reached;

    println!(
        "  Oracle:    {:.3}s  | comp_size={:<10} | max_norm={:<12} | primes={}",
        oracle_time.as_secs_f64(),
        oracle.origin_component_size,
        oracle.max_norm_reached,
        oracle.total_primes
    );
    println!(
        "  Shift-AND: {:.3}s  | comp_size={:<10} | max_norm={:<12} | primes={}",
        shift_time.as_secs_f64(),
        shift.origin_component_size,
        shift.max_norm_reached,
        shift.total_primes
    );
    println!(
        "  Speedup:   {:.2}x  | Match: {}",
        speedup,
        if match_ok { "OK" } else { "MISMATCH!" }
    );

    // Memory estimate for RectBitmap
    let radius = (s.norm_bound as f64).sqrt() as usize;
    let bmp_words_per_row = (radius + 1 + 63) / 64;
    let bmp_bytes = bmp_words_per_row * s.strip_height as usize * 8;
    println!(
        "  Bitmap per strip: {} words/row x {} rows = {:.1} MB",
        bmp_words_per_row,
        s.strip_height,
        bmp_bytes as f64 / 1048576.0
    );
}

fn main() {
    println!("Shift-AND BFS Benchmark");
    println!("=======================");
    println!("Comparing EarlyTermBfs (oracle) vs ShiftAndBfs");

    let scenarios = vec![
        Scenario {
            label: "k=5.099, norm=1e7 (baseline)",
            k: 5.099,
            norm_bound: 10_000_000,
            strip_height: 200,
            patience: 10,
        },
        Scenario {
            label: "k=5.099, norm=1e8",
            k: 5.099,
            norm_bound: 100_000_000,
            strip_height: 500,
            patience: 10,
        },
        Scenario {
            label: "k=5.099, norm=1e9",
            k: 5.099,
            norm_bound: 1_000_000_000,
            strip_height: 1000,
            patience: 10,
        },
        Scenario {
            label: "k=2.0, norm=1e6 (trapped)",
            k: 2.0,
            norm_bound: 1_000_000,
            strip_height: 50,
            patience: 5,
        },
        Scenario {
            label: "k=3.0, norm=1e7 (trapped)",
            k: 3.0,
            norm_bound: 10_000_000,
            strip_height: 100,
            patience: 5,
        },
    ];

    for scenario in &scenarios {
        run_scenario(scenario);
    }

    println!("\n=== Summary ===");
    println!("All benchmarks complete.");
}
