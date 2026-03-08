use std::sync::mpsc;
use std::thread;
use std::time::{Duration, Instant};
use tui_gaussian_moat_optimized::compute::early_term_bfs::EarlyTermBfs;
use tui_gaussian_moat_optimized::compute::ultimate_bfs::UltimateBfs;

fn main() {
    println!("=== Ultimate BFS Benchmark ===");
    println!("Threads available: {}", rayon::current_num_threads());
    println!();

    bench_case("k=5.099, norm=1e7", 10_000_000, 5.099, 1000, 100, None);
    bench_case("k=5.099, norm=1e8", 100_000_000, 5.099, 1000, 100, None);
    bench_case(
        "k=5.099, norm=1e9 (5m timeout)",
        1_000_000_000,
        5.099,
        1000,
        100,
        Some(Duration::from_secs(300)),
    );

    println!("=== Thread Scaling (Ultimate, k=5.099, norm=1e7) ===");
    for threads in [1, 2, 4, 8] {
        let pool = rayon::ThreadPoolBuilder::new()
            .num_threads(threads)
            .build()
            .unwrap();

        let start = Instant::now();
        let result = pool.install(|| UltimateBfs::new(10_000_000, 1000, 5.099, 100).run());
        let elapsed = start.elapsed();

        println!(
            "  {} threads: {:.3}s, size={}, max_norm={}, skip_rate={:.1}%",
            threads,
            elapsed.as_secs_f64(),
            result.origin_component_size,
            result.max_norm_reached,
            result.skip_rate(),
        );
    }
}

fn bench_case(
    label: &str,
    norm_bound: u64,
    step_size: f64,
    strip_height: u64,
    patience: u32,
    timeout: Option<Duration>,
) {
    println!("--- {} ---", label);
    println!("Thread count: {}", rayon::current_num_threads());

    match timeout {
        Some(limit) => {
            let seq = run_with_timeout(limit, move || {
                EarlyTermBfs::new(norm_bound, strip_height, step_size, patience).run()
            });
            let ult = run_with_timeout(limit, move || {
                UltimateBfs::new(norm_bound, strip_height, step_size, patience).run()
            });

            match seq.as_ref() {
                Some((res, elapsed)) => {
                    println!(
                        "EarlyTerm: {:.3}s, size={}, max_norm={}, primes={}",
                        elapsed.as_secs_f64(),
                        res.origin_component_size,
                        res.max_norm_reached,
                        res.total_primes,
                    );
                }
                None => println!("EarlyTerm: timed out after {:.0}s", limit.as_secs_f64()),
            }

            match ult.as_ref() {
                Some((res, elapsed)) => {
                    println!(
                        "Ultimate:  {:.3}s, size={}, max_norm={}, primes={}, skip_rate={:.1}%",
                        elapsed.as_secs_f64(),
                        res.origin_component_size,
                        res.max_norm_reached,
                        res.total_primes,
                        res.skip_rate(),
                    );
                }
                None => println!("Ultimate:  timed out after {:.0}s", limit.as_secs_f64()),
            }

            if let (Some((_, seq_elapsed)), Some((_, ult_elapsed))) = (&seq, &ult) {
                let speedup = seq_elapsed.as_secs_f64() / ult_elapsed.as_secs_f64();
                println!("Speedup: {:.2}x", speedup);
            }
        }
        None => {
            let seq_start = Instant::now();
            let seq = EarlyTermBfs::new(norm_bound, strip_height, step_size, patience).run();
            let seq_elapsed = seq_start.elapsed();

            let ult_start = Instant::now();
            let ult = UltimateBfs::new(norm_bound, strip_height, step_size, patience).run();
            let ult_elapsed = ult_start.elapsed();

            let speedup = seq_elapsed.as_secs_f64() / ult_elapsed.as_secs_f64();

            println!(
                "EarlyTerm: {:.3}s, size={}, max_norm={}, primes={}",
                seq_elapsed.as_secs_f64(),
                seq.origin_component_size,
                seq.max_norm_reached,
                seq.total_primes,
            );
            println!(
                "Ultimate:  {:.3}s, size={}, max_norm={}, primes={}, skip_rate={:.1}%",
                ult_elapsed.as_secs_f64(),
                ult.origin_component_size,
                ult.max_norm_reached,
                ult.total_primes,
                ult.skip_rate(),
            );
            println!("Speedup: {:.2}x", speedup);
        }
    }

    println!();
}

fn run_with_timeout<T, F>(timeout: Duration, f: F) -> Option<(T, Duration)>
where
    T: Send + 'static,
    F: FnOnce() -> T + Send + 'static,
{
    let (tx, rx) = mpsc::channel();

    thread::spawn(move || {
        let start = Instant::now();
        let result = f();
        let elapsed = start.elapsed();
        let _ = tx.send((result, elapsed));
    });

    rx.recv_timeout(timeout).ok()
}
