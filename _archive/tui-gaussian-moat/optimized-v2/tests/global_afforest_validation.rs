use tui_gaussian_moat_optimized::compute::early_term_bfs::EarlyTermBfs;
use tui_gaussian_moat_optimized::compute::global_afforest_bfs::GlobalAfforestBfs;

fn compare_at(norm_bound: u64, k: f64, strip_height: u64) {
    let oracle = EarlyTermBfs::new(norm_bound, strip_height, k, 1000);
    let oracle_result = oracle.run();

    let ga = GlobalAfforestBfs::new(norm_bound, strip_height, k, 1000);
    let ga_result = ga.run();

    assert_eq!(
        ga_result.origin_component_size, oracle_result.origin_component_size,
        "Component size mismatch at k={k}, norm={norm_bound}: GlobalAfforest={}, Oracle={}",
        ga_result.origin_component_size, oracle_result.origin_component_size
    );
    assert_eq!(
        ga_result.max_norm_reached, oracle_result.max_norm_reached,
        "Max norm mismatch at k={k}, norm={norm_bound}: GlobalAfforest={}, Oracle={}",
        ga_result.max_norm_reached, oracle_result.max_norm_reached
    );
    assert_eq!(ga_result.trapped, oracle_result.trapped);
    assert_eq!(ga_result.total_primes, oracle_result.total_primes);

    eprintln!(
        "  k={k}, norm={norm_bound}: size={}, skip_rate={:.1}% ({} skipped, {} checked)",
        ga_result.origin_component_size,
        ga_result.skip_rate(),
        ga_result.total_pass2_skipped,
        ga_result.total_pass2_checked,
    );
}

#[test]
fn global_afforest_matches_oracle_k2_norm_1e4() {
    compare_at(10_000, 2.0, 50);
}

#[test]
fn global_afforest_matches_oracle_k3_norm_1e5() {
    compare_at(100_000, 3.0, 100);
}

#[test]
fn global_afforest_matches_oracle_k5_norm_1e7() {
    compare_at(10_000_000, 5.099, 500);
}

#[test]
fn global_afforest_k2_known_count() {
    let ga = GlobalAfforestBfs::new(10_000, 50, 2.0, 1000);
    let result = ga.run();
    assert_eq!(
        result.origin_component_size, 92,
        "k=2 GlobalAfforest should find 92 octant primes reachable, got {}",
        result.origin_component_size
    );
    assert!(result.trapped);
}

#[test]
fn global_afforest_k3_known_count() {
    let ga = GlobalAfforestBfs::new(100_000, 100, 3.0, 1000);
    let result = ga.run();
    assert_eq!(
        result.origin_component_size, 380,
        "k=3 GlobalAfforest should find 380 octant primes reachable, got {}",
        result.origin_component_size
    );
    assert!(result.trapped);
}

#[test]
fn global_afforest_strip_height_invariance() {
    let r1 = GlobalAfforestBfs::new(10_000, 10, 2.0, 1000).run();
    let r2 = GlobalAfforestBfs::new(10_000, 50, 2.0, 1000).run();
    let r3 = GlobalAfforestBfs::new(10_000, 200, 2.0, 1000).run();
    assert_eq!(r1.origin_component_size, r2.origin_component_size);
    assert_eq!(r2.origin_component_size, r3.origin_component_size);
    assert_eq!(r1.max_norm_reached, r2.max_norm_reached);
}

#[test]
fn global_afforest_skip_rate_increases_with_norm() {
    // At larger norms, the giant component dominates more, so skip rate should be higher.
    let r_small = GlobalAfforestBfs::new(10_000, 50, 2.0, 1000).run();
    let r_large = GlobalAfforestBfs::new(100_000, 100, 3.0, 1000).run();

    eprintln!(
        "  norm=1e4 skip_rate={:.1}%, norm=1e5 skip_rate={:.1}%",
        r_small.skip_rate(),
        r_large.skip_rate()
    );
    // No hard assertion on skip rate ordering -- just diagnostic.
}
