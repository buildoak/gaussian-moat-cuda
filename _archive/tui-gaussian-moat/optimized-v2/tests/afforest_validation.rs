use tui_gaussian_moat_optimized::compute::afforest_bfs::AfforestBfs;
use tui_gaussian_moat_optimized::compute::hk_segmented::HkSegmentedBfs;

fn compare_at(norm_bound: u64, k: f64, strip_height: u64) {
    let hk = HkSegmentedBfs::new(norm_bound, strip_height, k);
    let hk_result = hk.run();

    let af = AfforestBfs::new(norm_bound, strip_height, k);
    let af_result = af.run();

    assert_eq!(
        af_result.origin_component_size, hk_result.origin_component_size,
        "Component size mismatch at k={k}, norm={norm_bound}: Afforest={}, HK={}",
        af_result.origin_component_size, hk_result.origin_component_size
    );
    assert_eq!(
        af_result.max_norm_reached, hk_result.max_norm_reached,
        "Max norm mismatch at k={k}, norm={norm_bound}: Afforest={}, HK={}",
        af_result.max_norm_reached, hk_result.max_norm_reached
    );
    assert_eq!(af_result.trapped, hk_result.trapped);
    assert_eq!(af_result.total_primes, hk_result.total_primes);

    eprintln!(
        "  k={k}, norm={norm_bound}: size={}, skip_rate={:.1}% ({} skipped, {} checked)",
        af_result.origin_component_size,
        af_result.pass2_primes_skipped as f64
            / (af_result.pass2_primes_skipped + af_result.pass2_primes_checked).max(1) as f64
            * 100.0,
        af_result.pass2_primes_skipped,
        af_result.pass2_primes_checked,
    );
}

#[test]
fn afforest_matches_hk_k2_norm_1e4() {
    compare_at(10_000, 2.0, 50);
}

#[test]
fn afforest_matches_hk_k3_norm_1e5() {
    compare_at(100_000, 3.0, 100);
}

#[test]
fn afforest_matches_hk_k5_norm_1e6() {
    compare_at(1_000_000, 5.099, 200);
}

#[test]
fn afforest_matches_hk_k5_norm_1e7() {
    compare_at(10_000_000, 5.099, 500);
}

#[test]
fn afforest_k2_known_count() {
    let af = AfforestBfs::new(10_000, 50, 2.0);
    let result = af.run();
    assert_eq!(
        result.origin_component_size, 92,
        "k=2 Afforest should find 92 octant primes reachable, got {}",
        result.origin_component_size
    );
    assert!(result.trapped);
}

#[test]
fn afforest_k3_known_count() {
    let af = AfforestBfs::new(100_000, 100, 3.0);
    let result = af.run();
    assert_eq!(
        result.origin_component_size, 380,
        "k=3 Afforest should find 380 octant primes reachable, got {}",
        result.origin_component_size
    );
    assert!(result.trapped);
}

#[test]
fn afforest_strip_height_invariance() {
    let r1 = AfforestBfs::new(10_000, 10, 2.0).run();
    let r2 = AfforestBfs::new(10_000, 50, 2.0).run();
    let r3 = AfforestBfs::new(10_000, 200, 2.0).run();
    assert_eq!(r1.origin_component_size, r2.origin_component_size);
    assert_eq!(r2.origin_component_size, r3.origin_component_size);
    assert_eq!(r1.max_norm_reached, r2.max_norm_reached);
}
