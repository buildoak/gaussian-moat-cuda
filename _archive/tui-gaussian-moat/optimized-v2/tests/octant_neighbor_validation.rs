use tui_gaussian_moat_optimized::compute::hk_octant::HkOctantBfs;
use tui_gaussian_moat_optimized::compute::hk_segmented::HkSegmentedBfs;

#[test]
fn test_octant_matches_standard_k2() {
    let standard = HkSegmentedBfs::new(10_000, 50, 2.0).run();
    let octant = HkOctantBfs::new(10_000, 50, 2.0).run();

    println!(
        "k=2.0 norm=10_000 strip=50 | standard(size={}, max_norm={}, trapped={}) octant(size={}, max_norm={}, trapped={})",
        standard.origin_component_size,
        standard.max_norm_reached,
        standard.trapped,
        octant.origin_component_size,
        octant.max_norm_reached,
        octant.trapped
    );

    assert_eq!(standard.origin_component_size, 92);
    assert_eq!(octant.origin_component_size, 92);
    assert!(standard.trapped);
    assert!(octant.trapped);
}

#[test]
fn test_octant_matches_standard_k3() {
    let standard = HkSegmentedBfs::new(100_000, 100, 3.0).run();
    let octant = HkOctantBfs::new(100_000, 100, 3.0).run();

    println!(
        "k=3.0 norm=100_000 strip=100 | standard(size={}, max_norm={}, trapped={}) octant(size={}, max_norm={}, trapped={})",
        standard.origin_component_size,
        standard.max_norm_reached,
        standard.trapped,
        octant.origin_component_size,
        octant.max_norm_reached,
        octant.trapped
    );

    assert_eq!(standard.origin_component_size, 380);
    assert_eq!(octant.origin_component_size, 380);
    assert!(standard.trapped);
    assert!(octant.trapped);
}

#[test]
fn test_octant_matches_standard_k5() {
    let standard = HkSegmentedBfs::new(10_000_000, 200, 5.099).run();
    let octant = HkOctantBfs::new(10_000_000, 200, 5.099).run();

    println!(
        "k=5.099 norm=10_000_000 strip=200 | standard(size={}, max_norm={}, trapped={}) octant(size={}, max_norm={}, trapped={})",
        standard.origin_component_size,
        standard.max_norm_reached,
        standard.trapped,
        octant.origin_component_size,
        octant.max_norm_reached,
        octant.trapped
    );

    assert_eq!(standard.origin_component_size, octant.origin_component_size);
    assert_eq!(standard.max_norm_reached, octant.max_norm_reached);
    assert_eq!(standard.trapped, octant.trapped);
}

#[test]
fn test_octant_strip_height_invariance() {
    let r10 = HkOctantBfs::new(10_000, 10, 2.0).run();
    let r50 = HkOctantBfs::new(10_000, 50, 2.0).run();
    let r200 = HkOctantBfs::new(10_000, 200, 2.0).run();

    println!(
        "k=2.0 norm=10_000 strip invariance | strip=10(size={}) strip=50(size={}) strip=200(size={})",
        r10.origin_component_size, r50.origin_component_size, r200.origin_component_size
    );

    assert_eq!(r10.origin_component_size, r50.origin_component_size);
    assert_eq!(r50.origin_component_size, r200.origin_component_size);
}
