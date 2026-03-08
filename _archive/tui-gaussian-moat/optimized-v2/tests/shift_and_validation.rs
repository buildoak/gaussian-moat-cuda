use tui_gaussian_moat_optimized::compute::early_term_bfs::EarlyTermBfs;
use tui_gaussian_moat_optimized::compute::shift_and_bfs::ShiftAndBfs;

#[test]
fn shift_and_k2_detects_trapping() {
    let result = ShiftAndBfs::new(1_000_000, 50, 2.0, 5).run();

    assert!(result.early_terminated, "k=2 should early-terminate");
    assert_eq!(
        result.origin_component_size, 92,
        "expected 92, got {}",
        result.origin_component_size
    );
    assert_eq!(
        result.max_norm_reached, 2053,
        "expected 2053, got {}",
        result.max_norm_reached
    );
    assert!(result.trapped);
}

#[test]
fn shift_and_k3_detects_trapping() {
    let result = ShiftAndBfs::new(10_000_000, 100, 3.0, 5).run();

    assert!(result.early_terminated, "k=3 should early-terminate");
    assert_eq!(
        result.origin_component_size, 380,
        "expected 380, got {}",
        result.origin_component_size
    );
    assert_eq!(
        result.max_norm_reached, 8737,
        "expected 8737, got {}",
        result.max_norm_reached
    );
    assert!(result.trapped);
}

#[test]
fn shift_and_matches_oracle_k5_norm1e5() {
    let norm_bound = 100_000;
    let strip_height = 200;
    let k = 5.099;
    let patience = 10;

    let oracle = EarlyTermBfs::new(norm_bound, strip_height, k, patience).run();
    let shift = ShiftAndBfs::new(norm_bound, strip_height, k, patience).run();

    assert_eq!(
        shift.origin_component_size, oracle.origin_component_size,
        "component size mismatch: shift={} oracle={}",
        shift.origin_component_size, oracle.origin_component_size
    );
    assert_eq!(
        shift.max_norm_reached, oracle.max_norm_reached,
        "max_norm mismatch: shift={} oracle={}",
        shift.max_norm_reached, oracle.max_norm_reached
    );
    assert_eq!(
        shift.total_primes, oracle.total_primes,
        "total_primes mismatch: shift={} oracle={}",
        shift.total_primes, oracle.total_primes
    );
}

#[test]
fn shift_and_matches_oracle_k5_norm1e6() {
    let norm_bound = 1_000_000;
    let strip_height = 200;
    let k = 5.099;
    let patience = 10;

    let oracle = EarlyTermBfs::new(norm_bound, strip_height, k, patience).run();
    let shift = ShiftAndBfs::new(norm_bound, strip_height, k, patience).run();

    assert_eq!(
        shift.origin_component_size, oracle.origin_component_size,
        "component size mismatch: shift={} oracle={}",
        shift.origin_component_size, oracle.origin_component_size
    );
    assert_eq!(
        shift.max_norm_reached, oracle.max_norm_reached,
        "max_norm mismatch: shift={} oracle={}",
        shift.max_norm_reached, oracle.max_norm_reached
    );
}

#[test]
fn shift_and_matches_oracle_k5_norm1e7() {
    let norm_bound = 10_000_000;
    let strip_height = 200;
    let k = 5.099;
    let patience = 10;

    let oracle = EarlyTermBfs::new(norm_bound, strip_height, k, patience).run();
    let shift = ShiftAndBfs::new(norm_bound, strip_height, k, patience).run();

    assert_eq!(
        shift.origin_component_size, oracle.origin_component_size,
        "component size mismatch at norm 1e7: shift={} oracle={}",
        shift.origin_component_size, oracle.origin_component_size
    );
    assert_eq!(
        shift.max_norm_reached, oracle.max_norm_reached,
        "max_norm mismatch at norm 1e7: shift={} oracle={}",
        shift.max_norm_reached, oracle.max_norm_reached
    );
    // Known value
    assert_eq!(
        shift.origin_component_size, 331_779,
        "expected 331779 at norm 1e7, got {}",
        shift.origin_component_size
    );
}

#[test]
fn shift_and_matches_oracle_k2_small() {
    let norm_bound = 10_000;
    let strip_height = 50;
    let k = 2.0;
    let patience = 5;

    let oracle = EarlyTermBfs::new(norm_bound, strip_height, k, patience).run();
    let shift = ShiftAndBfs::new(norm_bound, strip_height, k, patience).run();

    assert_eq!(shift.origin_component_size, oracle.origin_component_size);
    assert_eq!(shift.max_norm_reached, oracle.max_norm_reached);
    assert_eq!(shift.origin_component_size, 92);
}

#[test]
fn shift_and_strip_height_invariance() {
    let norm_bound = 100_000;
    let k = 2.0;
    let patience = 5;

    let r1 = ShiftAndBfs::new(norm_bound, 10, k, patience).run();
    let r2 = ShiftAndBfs::new(norm_bound, 50, k, patience).run();
    let r3 = ShiftAndBfs::new(norm_bound, 200, k, patience).run();

    assert_eq!(r1.origin_component_size, 92);
    assert_eq!(r2.origin_component_size, 92);
    assert_eq!(r3.origin_component_size, 92);
    assert_eq!(r1.max_norm_reached, r2.max_norm_reached);
    assert_eq!(r2.max_norm_reached, r3.max_norm_reached);
}
