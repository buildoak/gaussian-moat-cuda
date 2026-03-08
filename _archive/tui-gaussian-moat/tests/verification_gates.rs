use std::fs;

use tui_gaussian_moat::compute::bfs_cpu::CpuBfs;
use tui_gaussian_moat::compute::gaussian_gen::generate_gaussian_primes;
use tui_gaussian_moat::compute::rational_sieve::SegmentedSieve;

fn build_bitmap(norm_bound: u64) -> tui_gaussian_moat::compute::bitmap::OctantBitmap {
    let sieve = SegmentedSieve::new();
    let primes = sieve.sieve(norm_bound);
    generate_gaussian_primes(&primes, norm_bound)
}

fn load_reference_primes(path: &str) -> Vec<(i64, i64, u64)> {
    let content = fs::read_to_string(path).unwrap_or_else(|e| panic!("Failed to read {path}: {e}"));
    content
        .lines()
        .filter(|l| !l.trim().is_empty())
        .map(|line| {
            let parts: Vec<&str> = line.split(',').collect();
            let a: i64 = parts[0].trim().parse().unwrap();
            let b: i64 = parts[1].trim().parse().unwrap();
            let norm: u64 = parts[2].trim().parse().unwrap();
            (a, b, norm)
        })
        .collect()
}

fn count_first_quadrant_a_positive(
    bitmap: &tui_gaussian_moat::compute::bitmap::OctantBitmap,
    norm_bound: u64,
) -> usize {
    let radius = (norm_bound as f64).sqrt() as i64 + 1;
    let mut count = 0usize;
    for a in 1..=radius {
        for b in 0..=radius {
            let norm = (a * a + b * b) as u64;
            if norm > norm_bound {
                break;
            }
            if bitmap.is_prime(a, b) {
                count += 1;
            }
        }
    }
    count
}

// Gate 1: Gaussian prime counts match known values
#[test]
fn gate1_count_norm_10() {
    let bitmap = build_bitmap(10);
    assert_eq!(bitmap.count_all_quadrants(10), 16);
}

#[test]
fn gate1_count_norm_100() {
    let bitmap = build_bitmap(100);
    assert_eq!(bitmap.count_all_quadrants(100), 100);
}

#[test]
fn gate1_count_norm_1000() {
    let bitmap = build_bitmap(1000);
    assert_eq!(bitmap.count_all_quadrants(1000), 668);
}

#[test]
fn gate1_count_norm_10000() {
    let bitmap = build_bitmap(10000);
    assert_eq!(bitmap.count_all_quadrants(10000), 4928);
}

#[test]
fn gate1_count_norm_100000() {
    let bitmap = build_bitmap(100_000);
    assert_eq!(bitmap.count_all_quadrants(100_000), 38404);
}

#[test]
fn gate1_count_norm_1000000() {
    let bitmap = build_bitmap(1_000_000);
    assert_eq!(bitmap.count_all_quadrants(1_000_000), 313752);
}

#[test]
fn gate2_zebengberg_norm_1000() {
    let bitmap = build_bitmap(1000);
    let refs = load_reference_primes("validation/reference/primes_norm_1000.csv");
    assert_eq!(refs.len(), 167);
    for (a, b, norm) in &refs {
        assert!(
            bitmap.is_prime(*a, *b),
            "Expected ({a},{b}) norm={norm} to be prime"
        );
    }
}

#[test]
fn gate2_zebengberg_norm_10000() {
    let bitmap = build_bitmap(10000);
    let refs = load_reference_primes("validation/reference/primes_norm_10000.csv");
    assert_eq!(refs.len(), 1232);
    for (a, b, norm) in &refs {
        assert!(
            bitmap.is_prime(*a, *b),
            "Expected ({a},{b}) norm={norm} to be prime"
        );
    }
}

#[test]
fn gate2_zebengberg_norm_100000() {
    let bitmap = build_bitmap(100_000);
    let refs = load_reference_primes("validation/reference/primes_norm_100000.csv");
    assert_eq!(refs.len(), 9601);
    for (a, b, norm) in &refs {
        assert!(
            bitmap.is_prime(*a, *b),
            "Expected ({a},{b}) norm={norm} to be prime"
        );
    }
}

#[test]
fn gate2_reverse_count_norm_1000() {
    let bitmap = build_bitmap(1000);
    let count = count_first_quadrant_a_positive(&bitmap, 1000);
    assert_eq!(
        count, 167,
        "first quadrant count at norm 1000 should match zebengberg CSV"
    );
}

#[test]
fn gate2_reverse_count_norm_10000() {
    let bitmap = build_bitmap(10000);
    let count = count_first_quadrant_a_positive(&bitmap, 10000);
    assert_eq!(
        count, 1232,
        "first quadrant count at norm 10000 should match zebengberg CSV"
    );
}

// Gate 3: BFS octant counts match zebengberg reference
#[test]
fn gate3_octant_k2_norm_10000() {
    let bitmap = build_bitmap(10_000);
    let result = CpuBfs::flood_fill_octant(&bitmap, 2.0, 10_000);
    assert!(result.trapped, "k=2.0 should be trapped at norm 10000");
    assert_eq!(
        result.reachable_count, 92,
        "octant k=2 reachable should match zebengberg: 92"
    );
}

#[test]
fn gate3_octant_k3_norm_100000() {
    let bitmap = build_bitmap(100_000);
    let result = CpuBfs::flood_fill_octant(&bitmap, 3.0, 100_000);
    assert!(result.trapped, "k=3.0 should be trapped at norm 100000");
    assert_eq!(
        result.reachable_count, 380,
        "octant k=3 reachable should match zebengberg: 380"
    );
}

#[test]
#[ignore = "requires larger norm bound and longer runtime; run manually"]
fn gate3_octant_k35_norm_2000000() {
    let norm_bound = 2_000_000u64;
    let bitmap = build_bitmap(norm_bound);
    let result = CpuBfs::flood_fill_octant(&bitmap, 3.5, norm_bound);
    assert!(result.trapped, "k=3.5 should be trapped at norm 2000000");
    assert_eq!(
        result.reachable_count, 31_221,
        "octant k=3.5 reachable should match zebengberg: 31221"
    );
}

#[test]
#[ignore = "requires norm 1e8 and longer runtime; run manually"]
fn gate3_octant_k4_norm_100000000() {
    let norm_bound = 100_000_000u64;
    let bitmap = build_bitmap(norm_bound);
    let result = CpuBfs::flood_fill_octant(&bitmap, 4.0, norm_bound);
    assert!(result.trapped, "k=4.0 should be trapped at norm 100000000");
    assert_eq!(
        result.reachable_count, 347_638,
        "octant k=4 reachable should match zebengberg: 347638"
    );
}

// Gate 4: sqrt(26) moat reproduction (requires very large norm bound).
#[test]
#[ignore = "requires ~9 minutes and >1GB bitmap; run manually"]
fn gate4_sqrt26_moat_norm_20000000000() {
    let norm_bound = 20_000_000_000u64;
    let k = 5.0990f64;
    let bitmap = build_bitmap(norm_bound);
    let result = CpuBfs::flood_fill_octant(&bitmap, k, norm_bound);
    println!(
        "gate4 k={k} norm={norm_bound}: trapped={}, reachable={}, max_norm={}, levels={}",
        result.trapped, result.reachable_count, result.max_norm_reached, result.levels
    );

    assert!(
        result.trapped,
        "k=5.0990 should be trapped below sqrt(26) at norm 2*10^10"
    );
    assert_eq!(
        result.reachable_count, 273_791_624,
        "sqrt(26) boundary component size should match reproduction run"
    );
    assert_eq!(
        result.max_norm_reached, 17_870_092_549,
        "max norm should match reproduction run"
    );
    assert_eq!(
        result.levels, 58_909,
        "level count should match reproduction run"
    );
}

// Gate 5: placeholder for sqrt(36) reproduction.
#[test]
#[ignore = "requires segmented search and norm bounds far above 2*10^10"]
fn gate5_sqrt36_placeholder() {
    let estimated_required_norm = 100_000_000_000_000u64;
    assert!(estimated_required_norm > 20_000_000_000u64);
}

// Gate 6: Segmented BFS cross-validation
#[test]
fn gate6_segmented_matches_whole_k2() {
    use tui_gaussian_moat::compute::bfs_segmented::SegmentedBfs;
    let norm_bound = 10_000u64;
    let seg = SegmentedBfs::new(norm_bound, 50, 2.0);
    let result = seg.run();
    assert_eq!(result.origin_component_size, 92);
    assert!(result.trapped);
}

#[test]
fn gate6_segmented_matches_whole_k3() {
    use tui_gaussian_moat::compute::bfs_segmented::SegmentedBfs;
    let norm_bound = 100_000u64;
    let seg = SegmentedBfs::new(norm_bound, 100, 3.0);
    let result = seg.run();
    assert_eq!(result.origin_component_size, 380);
    assert!(result.trapped);
}

#[test]
#[ignore = "requires ~1min runtime"]
fn gate6_segmented_k4_norm_1e8() {
    use tui_gaussian_moat::compute::bfs_segmented::SegmentedBfs;
    let norm_bound = 100_000_000u64;
    let seg = SegmentedBfs::new(norm_bound, 500, 4.0);
    let result = seg.run();
    // Known from whole-bitmap BFS: k=4 trapped with 347638 octant primes
    assert_eq!(
        result.origin_component_size, 347_638,
        "segmented k=4 must match whole-bitmap result"
    );
    assert!(result.trapped);
}
