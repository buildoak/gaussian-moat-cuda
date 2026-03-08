use criterion::{black_box, criterion_group, criterion_main, Criterion};
use tui_gaussian_moat::compute::bfs_cpu::CpuBfs;
use tui_gaussian_moat::compute::gaussian_gen::generate_gaussian_primes;
use tui_gaussian_moat::compute::rational_sieve::SegmentedSieve;

fn build_bitmap(norm_bound: u64) -> tui_gaussian_moat::compute::bitmap::OctantBitmap {
    let sieve = SegmentedSieve::new();
    let primes = sieve.sieve(norm_bound);
    generate_gaussian_primes(&primes, norm_bound)
}

fn bench_bfs_k2_1e4(c: &mut Criterion) {
    let bitmap = build_bitmap(10_000);
    c.bench_function("bfs_k2_1e4", |b| {
        b.iter(|| CpuBfs::flood_fill(black_box(&bitmap), black_box(2.0), black_box(10_000)))
    });
}

fn bench_bfs_k3_1e5(c: &mut Criterion) {
    let bitmap = build_bitmap(100_000);
    c.bench_function("bfs_k3_1e5", |b| {
        b.iter(|| CpuBfs::flood_fill(black_box(&bitmap), black_box(3.0), black_box(100_000)))
    });
}

fn bench_bfs_k3_1e6(c: &mut Criterion) {
    let bitmap = build_bitmap(1_000_000);
    c.bench_function("bfs_k3_1e6", |b| {
        b.iter(|| CpuBfs::flood_fill(black_box(&bitmap), black_box(3.0), black_box(1_000_000)))
    });
}

fn bench_bfs_k6_1e6(c: &mut Criterion) {
    let bitmap = build_bitmap(1_000_000);
    c.bench_function("bfs_k6_1e6", |b| {
        b.iter(|| CpuBfs::flood_fill(black_box(&bitmap), black_box(6.0), black_box(1_000_000)))
    });
}

criterion_group!(
    benches,
    bench_bfs_k2_1e4,
    bench_bfs_k3_1e5,
    bench_bfs_k3_1e6,
    bench_bfs_k6_1e6
);
criterion_main!(benches);
