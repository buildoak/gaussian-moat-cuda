use criterion::{criterion_group, criterion_main, Criterion, BenchmarkId};
use tui_gaussian_moat_optimized::compute::segmented_sieve::StripSieve;
use tui_gaussian_moat_optimized::compute::donut_sieve::DonutSieve;

fn bench_strip_sieve(c: &mut Criterion) {
    let mut group = c.benchmark_group("sieve_throughput");

    for &norm_bound in &[1_000_000u64, 10_000_000] {
        group.bench_with_input(
            BenchmarkId::new("StripSieve", format!("norm_{norm_bound}")),
            &norm_bound,
            |b, &norm| {
                b.iter(|| {
                    let sieve = StripSieve::new(norm, 100);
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
                    let sieve = DonutSieve::new(norm, 100);
                    let total: usize = sieve.iter_strips().map(|s| s.count()).sum();
                    total
                });
            },
        );
    }
    group.finish();
}

criterion_group!(benches, bench_strip_sieve);
criterion_main!(benches);
