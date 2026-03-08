use tui_gaussian_moat_optimized::compute::aligned_bfs::AlignedBfs;
use tui_gaussian_moat_optimized::compute::hk_segmented::HkSegmentedBfs;

fn compare_at(norm_bound: u64, k: f64, strip_height: u64) {
    let hk = HkSegmentedBfs::new(norm_bound, strip_height, k);
    let hk_result = hk.run();

    let aligned = AlignedBfs::new(norm_bound, strip_height, k);
    let aligned_result = aligned.run();

    assert_eq!(
        hk_result.origin_component_size, aligned_result.origin_component_size,
        "Component size mismatch at k={k}, norm={norm_bound}: HK={}, Aligned={}",
        hk_result.origin_component_size, aligned_result.origin_component_size
    );
    assert_eq!(
        hk_result.max_norm_reached, aligned_result.max_norm_reached,
        "Max norm mismatch at k={k}, norm={norm_bound}: HK={}, Aligned={}",
        hk_result.max_norm_reached, aligned_result.max_norm_reached
    );
    assert_eq!(hk_result.trapped, aligned_result.trapped);
    assert_eq!(hk_result.total_primes, aligned_result.total_primes);
}

#[test]
fn aligned_matches_hk_k2_norm_1e4() {
    compare_at(10_000, 2.0, 50);
}

#[test]
fn aligned_matches_hk_k3_norm_1e5() {
    compare_at(100_000, 3.0, 100);
}

#[test]
fn aligned_matches_hk_k5_norm_1e6() {
    compare_at(1_000_000, 5.099, 200);
}

#[test]
fn aligned_k2_known_count() {
    let aligned = AlignedBfs::new(10_000, 50, 2.0);
    let result = aligned.run();
    assert_eq!(
        result.origin_component_size, 92,
        "k=2 aligned should find 92 octant primes reachable, got {}",
        result.origin_component_size
    );
    assert!(result.trapped);
}

#[test]
fn aligned_k3_known_count() {
    let aligned = AlignedBfs::new(100_000, 100, 3.0);
    let result = aligned.run();
    assert_eq!(
        result.origin_component_size, 380,
        "k=3 aligned should find 380 octant primes reachable, got {}",
        result.origin_component_size
    );
    assert!(result.trapped);
}

#[test]
fn aligned_strip_height_invariance() {
    let r1 = AlignedBfs::new(10_000, 10, 2.0).run();
    let r2 = AlignedBfs::new(10_000, 50, 2.0).run();
    let r3 = AlignedBfs::new(10_000, 200, 2.0).run();
    assert_eq!(r1.origin_component_size, r2.origin_component_size);
    assert_eq!(r2.origin_component_size, r3.origin_component_size);
    assert_eq!(r1.max_norm_reached, r2.max_norm_reached);
}
