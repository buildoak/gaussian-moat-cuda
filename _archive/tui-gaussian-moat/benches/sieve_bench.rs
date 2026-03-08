use criterion::{black_box, criterion_group, criterion_main, Criterion};
use tui_gaussian_moat::compute::gaussian_gen::generate_gaussian_primes;
use tui_gaussian_moat::compute::rational_sieve::SegmentedSieve;

fn bench_sieve_1e5(c: &mut Criterion) {
    let sieve = SegmentedSieve::new();
    c.bench_function("sieve_1e5", |b| b.iter(|| sieve.sieve(black_box(100_000))));
}

fn bench_sieve_1e6(c: &mut Criterion) {
    let sieve = SegmentedSieve::new();
    c.bench_function("sieve_1e6", |b| {
        b.iter(|| sieve.sieve(black_box(1_000_000)))
    });
}

fn bench_sieve_1e7(c: &mut Criterion) {
    let sieve = SegmentedSieve::new();
    c.bench_function("sieve_1e7", |b| {
        b.iter(|| sieve.sieve(black_box(10_000_000)))
    });
}

fn bench_generate_1e5(c: &mut Criterion) {
    let sieve = SegmentedSieve::new();
    let primes = sieve.sieve(100_000);
    c.bench_function("generate_1e5", |b| {
        b.iter(|| generate_gaussian_primes(black_box(&primes), black_box(100_000)))
    });
}

fn bench_generate_1e6(c: &mut Criterion) {
    let sieve = SegmentedSieve::new();
    let primes = sieve.sieve(1_000_000);
    c.bench_function("generate_1e6", |b| {
        b.iter(|| generate_gaussian_primes(black_box(&primes), black_box(1_000_000)))
    });
}

fn bench_full_pipeline_1e6(c: &mut Criterion) {
    let sieve = SegmentedSieve::new();
    c.bench_function("full_pipeline_1e6", |b| {
        b.iter(|| {
            let primes = sieve.sieve(black_box(1_000_000));
            generate_gaussian_primes(&primes, 1_000_000)
        })
    });
}

criterion_group!(
    benches,
    bench_sieve_1e5,
    bench_sieve_1e6,
    bench_sieve_1e7,
    bench_generate_1e5,
    bench_generate_1e6,
    bench_full_pipeline_1e6
);
criterion_main!(benches);
