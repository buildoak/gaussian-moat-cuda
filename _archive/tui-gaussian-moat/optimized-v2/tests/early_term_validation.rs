use tui_gaussian_moat_optimized::compute::early_term_bfs::EarlyTermBfs;
use tui_gaussian_moat_optimized::compute::hk_segmented::HkSegmentedBfs;

#[test]
fn early_term_k2_detects_trapping() {
    let result = EarlyTermBfs::new(1_000_000, 50, 2.0, 5).run();

    assert!(result.early_terminated, "k=2 should early-terminate");
    assert_eq!(result.origin_component_size, 92);
    assert_eq!(result.max_norm_reached, 2053);
    assert!(result.trapped);
    assert!(
        result.strips_processed < result.total_strips,
        "expected early stop, got strips_processed={} total_strips={}",
        result.strips_processed,
        result.total_strips
    );
}

#[test]
fn early_term_k3_detects_trapping() {
    let result = EarlyTermBfs::new(10_000_000, 100, 3.0, 5).run();

    assert!(result.early_terminated, "k=3 should early-terminate");
    assert_eq!(result.origin_component_size, 380);
    assert_eq!(result.max_norm_reached, 8737);
    assert!(result.trapped);
    assert!(
        result.strips_processed < result.total_strips,
        "expected early stop, got strips_processed={} total_strips={}",
        result.strips_processed,
        result.total_strips
    );
}

#[test]
fn early_term_matches_hk_no_trapping() {
    let norm_bound = 100_000;
    let strip_height = 200;
    let k = 5.099;
    let patience = 10;

    let early = EarlyTermBfs::new(norm_bound, strip_height, k, patience).run();
    let hk = HkSegmentedBfs::new(norm_bound, strip_height, k).run();

    assert!(
        !early.early_terminated,
        "k={k} should keep growing and run to completion at norm_bound={norm_bound}"
    );
    assert_eq!(early.origin_component_size, hk.origin_component_size);
    assert_eq!(early.max_norm_reached, hk.max_norm_reached);
    assert_eq!(early.strips_processed, early.total_strips);
}

#[test]
fn early_term_matches_hk_with_trapping() {
    let norm_bound = 10_000;
    let strip_height = 50;
    let k = 2.0;
    let patience = 5;

    let early = EarlyTermBfs::new(norm_bound, strip_height, k, patience).run();
    let hk = HkSegmentedBfs::new(norm_bound, strip_height, k).run();

    assert_eq!(early.origin_component_size, hk.origin_component_size);
    assert_eq!(early.max_norm_reached, hk.max_norm_reached);
}

#[test]
fn early_term_patience_effect() {
    let r_fast = EarlyTermBfs::new(1_000_000, 50, 2.0, 3).run();
    let r_slow = EarlyTermBfs::new(1_000_000, 50, 2.0, 10).run();

    assert_eq!(r_fast.origin_component_size, 92);
    assert_eq!(r_slow.origin_component_size, 92);
    assert_eq!(r_fast.max_norm_reached, r_slow.max_norm_reached);
    assert!(
        r_fast.strips_processed < r_slow.strips_processed,
        "expected lower patience to stop sooner, got fast={} slow={}",
        r_fast.strips_processed,
        r_slow.strips_processed
    );
}

#[test]
fn early_term_strip_height_invariance() {
    let norm_bound = 100_000;
    let k = 2.0;
    let patience = 5;

    let r1 = EarlyTermBfs::new(norm_bound, 10, k, patience).run();
    let r2 = EarlyTermBfs::new(norm_bound, 50, k, patience).run();
    let r3 = EarlyTermBfs::new(norm_bound, 200, k, patience).run();

    assert_eq!(r1.origin_component_size, 92);
    assert_eq!(r2.origin_component_size, 92);
    assert_eq!(r3.origin_component_size, 92);
    assert_eq!(r1.max_norm_reached, r2.max_norm_reached);
    assert_eq!(r2.max_norm_reached, r3.max_norm_reached);
}
