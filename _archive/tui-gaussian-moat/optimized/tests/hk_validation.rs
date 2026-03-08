use tui_gaussian_moat_optimized::compute::bfs_segmented::SegmentedBfs;
use tui_gaussian_moat_optimized::compute::hk_segmented::HkSegmentedBfs;

fn compare_at(norm_bound: u64, k: f64, strip_height: u64) {
    let bfs = SegmentedBfs::new(norm_bound, strip_height, k);
    let bfs_result = bfs.run();

    let hk = HkSegmentedBfs::new(norm_bound, strip_height, k);
    let hk_result = hk.run();

    assert_eq!(
        bfs_result.origin_component_size, hk_result.origin_component_size,
        "Component size mismatch at k={k}, norm={norm_bound}: BFS={}, HK={}",
        bfs_result.origin_component_size, hk_result.origin_component_size
    );
    assert_eq!(
        bfs_result.max_norm_reached, hk_result.max_norm_reached,
        "Max norm mismatch at k={k}, norm={norm_bound}: BFS={}, HK={}",
        bfs_result.max_norm_reached, hk_result.max_norm_reached
    );
    assert_eq!(bfs_result.trapped, hk_result.trapped);
    assert_eq!(bfs_result.total_primes, hk_result.total_primes);
}

#[test]
fn hk_matches_bfs_k2_norm_1e4() {
    compare_at(10_000, 2.0, 50);
}

#[test]
fn hk_matches_bfs_k3_norm_1e5() {
    compare_at(100_000, 3.0, 100);
}

#[test]
fn hk_matches_bfs_k5_norm_1e6() {
    compare_at(1_000_000, 5.099, 200);
}

#[test]
fn hk_k2_known_count() {
    let hk = HkSegmentedBfs::new(10_000, 50, 2.0);
    let result = hk.run();
    assert_eq!(
        result.origin_component_size, 92,
        "k=2 HK should find 92 octant primes reachable, got {}",
        result.origin_component_size
    );
    assert!(result.trapped);
}

#[test]
fn hk_k3_known_count() {
    let hk = HkSegmentedBfs::new(100_000, 100, 3.0);
    let result = hk.run();
    assert_eq!(
        result.origin_component_size, 380,
        "k=3 HK should find 380 octant primes reachable, got {}",
        result.origin_component_size
    );
    assert!(result.trapped);
}

#[test]
fn hk_strip_height_invariance() {
    let r1 = HkSegmentedBfs::new(10_000, 10, 2.0).run();
    let r2 = HkSegmentedBfs::new(10_000, 50, 2.0).run();
    let r3 = HkSegmentedBfs::new(10_000, 200, 2.0).run();
    assert_eq!(r1.origin_component_size, r2.origin_component_size);
    assert_eq!(r2.origin_component_size, r3.origin_component_size);
    assert_eq!(r1.max_norm_reached, r2.max_norm_reached);
}
