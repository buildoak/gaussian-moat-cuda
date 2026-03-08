use tui_gaussian_moat_optimized::compute::early_term_bfs::EarlyTermBfs;
use tui_gaussian_moat_optimized::compute::ultimate_bfs::UltimateBfs;

fn compare_at(norm_bound: u64, k: f64, strip_height: u64) {
    let oracle = EarlyTermBfs::new(norm_bound, strip_height, k, 1000);
    let oracle_result = oracle.run();

    let ultimate = UltimateBfs::new(norm_bound, strip_height, k, 1000);
    let ultimate_result = ultimate.run();

    assert_eq!(
        ultimate_result.origin_component_size, oracle_result.origin_component_size,
        "Component size mismatch at k={k}, norm={norm_bound}: Ultimate={}, Oracle={}",
        ultimate_result.origin_component_size, oracle_result.origin_component_size
    );
    assert_eq!(
        ultimate_result.max_norm_reached, oracle_result.max_norm_reached,
        "Max norm mismatch at k={k}, norm={norm_bound}: Ultimate={}, Oracle={}",
        ultimate_result.max_norm_reached, oracle_result.max_norm_reached
    );
    assert_eq!(ultimate_result.trapped, oracle_result.trapped);
    assert_eq!(ultimate_result.total_primes, oracle_result.total_primes);

    eprintln!(
        "  k={k}, norm={norm_bound}: size={}, skip_rate={:.1}% ({} skipped, {} checked)",
        ultimate_result.origin_component_size,
        ultimate_result.skip_rate(),
        ultimate_result.total_pass2_skipped,
        ultimate_result.total_pass2_checked,
    );
}

#[test]
fn ultimate_matches_oracle_k2_norm_1e4() {
    compare_at(10_000, 2.0, 50);
}

#[test]
fn ultimate_matches_oracle_k3_norm_1e5() {
    compare_at(100_000, 3.0, 100);
}

#[test]
fn ultimate_matches_oracle_k5_norm_1e6() {
    compare_at(1_000_000, 5.099, 200);
}

#[test]
fn ultimate_matches_oracle_k5_norm_1e7() {
    compare_at(10_000_000, 5.099, 500);
}

#[test]
fn ultimate_k2_known_count() {
    let ultimate = UltimateBfs::new(10_000, 50, 2.0, 1000);
    let result = ultimate.run();
    assert_eq!(
        result.origin_component_size, 92,
        "k=2 Ultimate should find 92 octant primes reachable, got {}",
        result.origin_component_size
    );
    assert!(result.trapped);
}

#[test]
fn ultimate_k3_known_count() {
    let ultimate = UltimateBfs::new(100_000, 100, 3.0, 1000);
    let result = ultimate.run();
    assert_eq!(
        result.origin_component_size, 380,
        "k=3 Ultimate should find 380 octant primes reachable, got {}",
        result.origin_component_size
    );
    assert!(result.trapped);
}

#[test]
fn ultimate_strip_height_invariance() {
    let r1 = UltimateBfs::new(10_000, 10, 2.0, 1000).run();
    let r2 = UltimateBfs::new(10_000, 50, 2.0, 1000).run();
    let r3 = UltimateBfs::new(10_000, 200, 2.0, 1000).run();
    assert_eq!(r1.origin_component_size, r2.origin_component_size);
    assert_eq!(r2.origin_component_size, r3.origin_component_size);
    assert_eq!(r1.max_norm_reached, r2.max_norm_reached);
}
