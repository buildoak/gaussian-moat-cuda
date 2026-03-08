use std::time::Instant;
use tui_gaussian_moat_optimized::compute::early_term_bfs::EarlyTermBfs;

fn run_case(label: &str, k: f64, norm_bound: u64, strip_height: u64, patience: u32) {
    println!("\n============================================================");
    println!("{}", label);
    println!("============================================================");
    println!(
        "Parameters: k={}, norm_bound={}, strip_height={}, patience={}",
        k, norm_bound, strip_height, patience
    );
    println!();

    let start = Instant::now();
    let bfs = EarlyTermBfs::new(norm_bound, strip_height, k, patience);
    let result = bfs.run();
    let wall = start.elapsed();

    // Determine status
    let status = if result.trapped { "TRAPPED" } else { "ESCAPED" };

    println!();
    println!("--- Results for k={} ---", k);
    println!("Status:                  {}", status);
    println!("Early terminated:        {}", result.early_terminated);
    println!("Origin component size:   {}", result.origin_component_size);
    println!(
        "Max norm reached:        {} ({:.3e})",
        result.max_norm_reached, result.max_norm_reached as f64
    );
    println!(
        "Strips processed:        {} / {}",
        result.strips_processed, result.total_strips
    );
    println!("Total primes:            {}", result.total_primes);
    println!("Wall clock time:         {:.2}s", wall.as_secs_f64());
    let avg_per_strip = if result.strips_processed > 0 {
        wall.as_secs_f64() / result.strips_processed as f64
    } else {
        0.0
    };
    println!("Avg time per strip:      {:.4}s", avg_per_strip);
    println!();
}

fn main() {
    println!("sqrt(26) Full Validation Runner");
    println!("================================");
    println!("Norm bound: 20,000,000,000 (2e10)");
    println!("Strip height: 1000");
    println!("Patience: 10 strips without growth");
    println!();

    // Case 1: k = 5.0990 (sqrt(26) - epsilon) -- should be TRAPPED
    run_case(
        "Case 1: k = 5.0990 (below sqrt(26)) -- expect TRAPPED",
        5.0990,
        20_000_000_000,
        1000,
        10,
    );

    // Case 2: k = 5.0991 (sqrt(26) + epsilon) -- should ESCAPE
    run_case(
        "Case 2: k = 5.0991 (above sqrt(26)) -- expect ESCAPED",
        5.0991,
        20_000_000_000,
        1000,
        10,
    );

    println!("\n================================");
    println!("Validation Summary");
    println!("================================");
    println!(
        "Expected: k=5.0990 TRAPPED with ~273,791,624 octant primes, max_norm ~17,870,092,549"
    );
    println!("Expected: k=5.0991 ESCAPED (component reaches norm_bound)");
    println!("sqrt(26) = 5.0990195...");
}
