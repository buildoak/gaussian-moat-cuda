use std::time::Instant;
use tui_gaussian_moat_optimized::compute::early_term_bfs::EarlyTermBfs;
use tui_gaussian_moat_optimized::compute::rayon_bfs::RayonBfs;

fn main() {
    println!("=== Rayon BFS Benchmark ===");
    println!("Threads available: {}", rayon::current_num_threads());
    println!();

    // Benchmark at norm=1e7, k=5.099
    bench_case("k=5.099, norm=1e7", 10_000_000, 5.099, 1000, 100);

    // Benchmark at norm=1e8, k=5.099 (larger, more primes)
    bench_case("k=5.099, norm=1e8", 100_000_000, 5.099, 1000, 100);

    // Thread scaling test at norm=1e7
    println!("=== Thread Scaling (k=5.099, norm=1e7) ===");
    for threads in [1, 2, 4, 8] {
        // Set RAYON_NUM_THREADS at runtime via rayon::ThreadPoolBuilder
        let pool = rayon::ThreadPoolBuilder::new()
            .num_threads(threads)
            .build()
            .unwrap();

        let start = Instant::now();
        let result = pool.install(|| RayonBfs::new(10_000_000, 1000, 5.099, 100).run());
        let elapsed = start.elapsed();

        println!(
            "  {} threads: {:.3}s, size={}, max_norm={}",
            threads,
            elapsed.as_secs_f64(),
            result.origin_component_size,
            result.max_norm_reached,
        );
    }
}

fn bench_case(label: &str, norm_bound: u64, step_size: f64, strip_height: u64, patience: u32) {
    println!("--- {} ---", label);

    // Sequential
    let start = Instant::now();
    let seq = EarlyTermBfs::new(norm_bound, strip_height, step_size, patience).run();
    let seq_time = start.elapsed();

    println!(
        "Sequential: {:.3}s, size={}, max_norm={}, primes={}",
        seq_time.as_secs_f64(),
        seq.origin_component_size,
        seq.max_norm_reached,
        seq.total_primes,
    );

    // Parallel (all cores)
    let start = Instant::now();
    let par = RayonBfs::new(norm_bound, strip_height, step_size, patience).run();
    let par_time = start.elapsed();

    let speedup = seq_time.as_secs_f64() / par_time.as_secs_f64();

    println!(
        "Parallel:   {:.3}s, size={}, max_norm={}, primes={}",
        par_time.as_secs_f64(),
        par.origin_component_size,
        par.max_norm_reached,
        par.total_primes,
    );
    println!("Speedup: {:.2}x", speedup);
    println!();
}
