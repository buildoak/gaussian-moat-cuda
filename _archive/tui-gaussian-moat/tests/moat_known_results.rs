use tui_gaussian_moat::compute::bfs_cpu::CpuBfs;
use tui_gaussian_moat::compute::gaussian_gen::generate_gaussian_primes;
use tui_gaussian_moat::compute::rational_sieve::SegmentedSieve;

fn build_bitmap(norm_bound: u64) -> tui_gaussian_moat::compute::bitmap::OctantBitmap {
    let sieve = SegmentedSieve::new();
    let primes = sieve.sieve(norm_bound);
    generate_gaussian_primes(&primes, norm_bound)
}

/// Gate 3: BFS results match Python prototype (moat_verification_results.json).
#[test]
fn gate3_bfs_k2_norm_10000() {
    let bitmap = build_bitmap(10_000);
    let result = CpuBfs::flood_fill(&bitmap, 2.0, 10_000);
    assert!(result.trapped, "k=2 should be trapped at norm_bound=10000");
    assert_eq!(
        result.reachable_count, 720,
        "k=2 reachable count should be 720"
    );
    assert_eq!(result.max_norm_reached, 2053, "k=2 max norm should be 2053");
}

#[test]
fn gate3_bfs_k3_norm_100000() {
    let bitmap = build_bitmap(100_000);
    let result = CpuBfs::flood_fill(&bitmap, 3.0, 100_000);
    assert!(result.trapped, "k=3 should be trapped at norm_bound=100000");
    assert_eq!(
        result.reachable_count, 2996,
        "k=3 reachable count should be 2996"
    );
    assert_eq!(result.max_norm_reached, 8737, "k=3 max norm should be 8737");
}
