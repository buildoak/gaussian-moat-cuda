use criterion::{criterion_group, criterion_main, BenchmarkId, Criterion};
use tui_gaussian_moat_optimized::compute::donut_block_sieve::DonutBlockSieve;
use tui_gaussian_moat_optimized::compute::donut_sieve::DonutSieve;
use tui_gaussian_moat_optimized::compute::segmented_sieve::StripSieve;

fn bench_three_way(c: &mut Criterion) {
    let mut group = c.benchmark_group("sieve_three_way");
    group.sample_size(10);

    for &norm_bound in &[1_000_000u64, 10_000_000] {
        let strip_height = 100u64;

        group.bench_with_input(
            BenchmarkId::new("StripSieve", format!("norm_{norm_bound}")),
            &norm_bound,
            |b, &norm| {
                b.iter(|| {
                    let sieve = StripSieve::new(norm, strip_height);
                    let total: usize = sieve.iter_strips().map(|s| s.count()).sum();
                    total
                });
            },
        );

        group.bench_with_input(
            BenchmarkId::new("DonutSieve", format!("norm_{norm_bound}")),
            &norm_bound,
            |b, &norm| {
                b.iter(|| {
                    let sieve = DonutSieve::new(norm, strip_height);
                    let total: usize = sieve.iter_strips().map(|s| s.count()).sum();
                    total
                });
            },
        );

        group.bench_with_input(
            BenchmarkId::new("DonutBlockSieve", format!("norm_{norm_bound}")),
            &norm_bound,
            |b, &norm| {
                b.iter(|| {
                    let sieve = DonutBlockSieve::new(norm, strip_height);
                    let total: usize = sieve.iter_strips().map(|s| s.count()).sum();
                    total
                });
            },
        );
    }
    group.finish();
}

criterion_group!(benches, bench_three_way);
criterion_main!(benches);
