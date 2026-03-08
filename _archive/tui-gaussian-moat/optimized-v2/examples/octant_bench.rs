use std::time::Instant;
use tui_gaussian_moat_optimized::compute::hk_octant::HkOctantBfs;
use tui_gaussian_moat_optimized::compute::hk_segmented::HkSegmentedBfs;

fn bench_at(norm: u64, k: f64, strip_height: u64) {
    let start = Instant::now();
    let segmented = HkSegmentedBfs::new(norm, strip_height, k).run();
    let segmented_time = start.elapsed();

    let start = Instant::now();
    let octant = HkOctantBfs::new(norm, strip_height, k).run();
    let octant_time = start.elapsed();

    assert_eq!(
        segmented.origin_component_size, octant.origin_component_size,
        "origin_component_size mismatch at norm={}",
        norm
    );
    assert_eq!(
        segmented.trapped, octant.trapped,
        "trapped mismatch at norm={}",
        norm
    );

    let speedup = if octant_time.as_nanos() == 0 {
        f64::INFINITY
    } else {
        segmented_time.as_secs_f64() / octant_time.as_secs_f64()
    };

    println!(
        "| {:>12} | {:<15} | {:>21} | {:>7} | {:>11.3}s |",
        norm,
        "HkSegmentedBfs",
        segmented.origin_component_size,
        segmented.trapped,
        segmented_time.as_secs_f64()
    );
    println!(
        "| {:>12} | {:<15} | {:>21} | {:>7} | {:>11.3}s |",
        norm,
        "HkOctantBfs",
        octant.origin_component_size,
        octant.trapped,
        octant_time.as_secs_f64()
    );
    println!(
        "| {:>12} | {:<15} | {:>21} | {:>7} | {:>11.2}x |",
        norm, "Speedup", "-", "-", speedup
    );
    println!("+--------------+-----------------+-----------------------+---------+--------------+");
}

fn main() {
    let k = 5.099;
    let strip_height = 200;

    println!("k={}, strip_height={}", k, strip_height);
    println!("+--------------+-----------------+-----------------------+---------+--------------+");
    println!("|         norm | implementation  | origin_component_size | trapped |    wall_time |");
    println!("+--------------+-----------------+-----------------------+---------+--------------+");

    bench_at(10_000_000, k, strip_height);
    bench_at(100_000_000, k, strip_height);
}
