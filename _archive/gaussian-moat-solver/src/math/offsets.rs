use std::sync::OnceLock;

/// Precomputed neighbor offset tables for connectivity checking.
/// For k² = 36 (strict inequality: dx² + dy² < 36)

/// The 18 octant offsets (0 <= db <= da) for k² = 36
pub const OCTANT_OFFSETS_36: [(i32, i32); 18] = [
    (1, 0), // norm = 1
    (1, 1), // norm = 2
    (2, 0), // norm = 4
    (2, 1), // norm = 5
    (2, 2), // norm = 8
    (3, 0), // norm = 9
    (3, 1), // norm = 10
    (3, 2), // norm = 13
    (4, 0), // norm = 16
    (4, 1), // norm = 17
    (3, 3), // norm = 18
    (4, 2), // norm = 20
    (4, 3), // norm = 25
    (4, 4), // norm = 32
    (5, 0), // norm = 25
    (5, 1), // norm = 26
    (5, 2), // norm = 29
    (5, 3), // norm = 34
];

/// Expand octant offsets to full plane (all sign combinations and coordinate swaps).
/// For (da, db) where da != db and both nonzero: 8 variants (±da, ±db) × (swap/no-swap)
/// For (da, 0): 4 variants (±da, 0) and (0, ±da)
/// For (da, da): 4 variants (±da, ±da)
pub fn full_plane_offsets(k_squared: u64) -> Vec<(i32, i32)> {
    let mut offsets = Vec::new();

    match k_squared {
        36 => {
            for &(da, db) in &OCTANT_OFFSETS_36 {
                expand_offset_to_plane(da, db, &mut offsets);
            }
        }
        _ => {
            // For other k_squared values, generate dynamically
            let limit = (k_squared as f64).sqrt() as i32;
            for da in 0..=limit {
                for db in 0..=da {
                    let norm = da * da + db * db;
                    if (norm as u64) < k_squared {
                        expand_offset_to_plane(da, db, &mut offsets);
                    }
                }
            }
        }
    }

    // Remove duplicates and sort
    offsets.sort_unstable();
    offsets.dedup();
    offsets
}

/// Helper function to expand a single octant offset to all plane positions
fn expand_offset_to_plane(da: i32, db: i32, offsets: &mut Vec<(i32, i32)>) {
    if da == 0 && db == 0 {
        offsets.push((0, 0));
        return;
    }

    if da == db && da != 0 {
        // Diagonal case: 4 variants (±da, ±da)
        offsets.extend_from_slice(&[(da, db), (-da, db), (da, -db), (-da, -db)]);
    } else if db == 0 {
        // Axis case: 4 variants (±da, 0) and (0, ±da)
        offsets.extend_from_slice(&[(da, 0), (-da, 0), (0, da), (0, -da)]);
    } else {
        // General case: 8 variants (±da, ±db) and (±db, ±da)
        offsets.extend_from_slice(&[
            (da, db),
            (-da, db),
            (da, -db),
            (-da, -db),
            (db, da),
            (-db, da),
            (db, -da),
            (-db, -da),
        ]);
    }
}

/// Get precomputed offsets for common k_squared values
pub fn get_offsets(k_squared: u64) -> &'static [(i32, i32)] {
    static OFFSETS_20: OnceLock<Vec<(i32, i32)>> = OnceLock::new();
    static OFFSETS_26: OnceLock<Vec<(i32, i32)>> = OnceLock::new();
    static OFFSETS_32: OnceLock<Vec<(i32, i32)>> = OnceLock::new();
    static OFFSETS_34: OnceLock<Vec<(i32, i32)>> = OnceLock::new();
    static OFFSETS_36: OnceLock<Vec<(i32, i32)>> = OnceLock::new();

    match k_squared {
        20 => OFFSETS_20.get_or_init(|| generate_offsets(20)).as_slice(),
        26 => OFFSETS_26.get_or_init(|| generate_offsets(26)).as_slice(),
        32 => OFFSETS_32.get_or_init(|| generate_offsets(32)).as_slice(),
        34 => OFFSETS_34.get_or_init(|| generate_offsets(34)).as_slice(),
        36 => OFFSETS_36.get_or_init(|| generate_offsets(36)).as_slice(),
        _ => panic!("Unsupported k_squared value: {}", k_squared),
    }
}

fn generate_offsets(k_squared: u64) -> Vec<(i32, i32)> {
    let mut offsets = Vec::new();
    let limit = (k_squared as f64).sqrt() as i32 + 1;
    for da in -limit..=limit {
        for db in -limit..=limit {
            let norm = (da as i64 * da as i64 + db as i64 * db as i64) as u64;
            if norm > 0 && norm < k_squared {
                offsets.push((da, db));
            }
        }
    }
    offsets.sort_unstable();
    offsets
}

/// Get offsets where da + db is even (same parity for Gaussian primes from p ≡ 1 mod 4)
pub fn even_parity_offsets(k_squared: u64) -> Vec<(i32, i32)> {
    full_plane_offsets(k_squared)
        .into_iter()
        .filter(|&(da, db)| (da + db) % 2 == 0)
        .collect()
}

/// Get offsets where da + db is odd (different parity for Gaussian primes from p ≡ 1 mod 4)
pub fn odd_parity_offsets(k_squared: u64) -> Vec<(i32, i32)> {
    full_plane_offsets(k_squared)
        .into_iter()
        .filter(|&(da, db)| (da + db).rem_euclid(2) == 1)
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_octant_offsets_36_count() {
        assert_eq!(OCTANT_OFFSETS_36.len(), 18);
    }

    #[test]
    fn test_octant_offsets_36_norms() {
        for &(da, db) in &OCTANT_OFFSETS_36 {
            let norm = da * da + db * db;
            assert!(norm < 36, "Offset ({}, {}) has norm {} >= 36", da, db, norm);
            assert!(
                db >= 0 && db <= da,
                "Offset ({}, {}) not in first octant",
                da,
                db
            );
        }
    }

    #[test]
    fn test_full_plane_offsets_36_count() {
        let offsets = full_plane_offsets(36);
        assert_eq!(offsets.len(), 108, "Expected 108 offsets for k² = 36");
    }

    #[test]
    fn test_full_plane_offsets_36_bounds() {
        let offsets = full_plane_offsets(36);
        for &(da, db) in &offsets {
            let norm = da * da + db * db;
            assert!(norm < 36, "Offset ({}, {}) has norm {} >= 36", da, db, norm);
        }
    }

    #[test]
    fn test_excludes_6_0() {
        let offsets = full_plane_offsets(36);
        // (6, 0) has norm = 36, should be excluded by strict inequality
        assert!(!offsets.contains(&(6, 0)));
        assert!(!offsets.contains(&(-6, 0)));
        assert!(!offsets.contains(&(0, 6)));
        assert!(!offsets.contains(&(0, -6)));
    }

    #[test]
    fn test_includes_5_3() {
        let offsets = full_plane_offsets(36);
        // (5, 3) has norm = 34 < 36, should be included
        assert!(offsets.contains(&(5, 3)));
        assert!(offsets.contains(&(-5, 3)));
        assert!(offsets.contains(&(5, -3)));
        assert!(offsets.contains(&(-5, -3)));
        assert!(offsets.contains(&(3, 5)));
        assert!(offsets.contains(&(-3, 5)));
        assert!(offsets.contains(&(3, -5)));
        assert!(offsets.contains(&(-3, -5)));
    }

    #[test]
    fn test_parity_offsets_sum() {
        let all_offsets = full_plane_offsets(36);
        let even_offsets = even_parity_offsets(36);
        let odd_offsets = odd_parity_offsets(36);

        assert_eq!(
            even_offsets.len() + odd_offsets.len(),
            all_offsets.len(),
            "Even and odd parity offsets should sum to total count"
        );
    }

    #[test]
    fn test_parity_offsets_correctness() {
        let even_offsets = even_parity_offsets(36);
        let odd_offsets = odd_parity_offsets(36);

        for &(da, db) in &even_offsets {
            assert_eq!(
                (da + db) % 2,
                0,
                "Offset ({}, {}) should have even parity",
                da,
                db
            );
        }

        for &(da, db) in &odd_offsets {
            assert_eq!(
                (da + db).rem_euclid(2),
                1,
                "Offset ({}, {}) should have odd parity",
                da,
                db
            );
        }
    }

    #[test]
    fn test_get_offsets() {
        let offsets_20 = get_offsets(20);
        let offsets_36 = get_offsets(36);

        assert_eq!(offsets_20.len(), 60);
        assert_eq!(offsets_36.len(), 108);

        // Check that all offsets are within bounds
        for &(da, db) in offsets_20 {
            assert!(da * da + db * db < 20);
        }
        for &(da, db) in offsets_36 {
            assert!(da * da + db * db < 36);
        }
    }

    #[test]
    fn test_expand_offset_diagonal() {
        let mut offsets = Vec::new();
        expand_offset_to_plane(3, 3, &mut offsets);

        assert_eq!(offsets.len(), 4);
        assert!(offsets.contains(&(3, 3)));
        assert!(offsets.contains(&(-3, 3)));
        assert!(offsets.contains(&(3, -3)));
        assert!(offsets.contains(&(-3, -3)));
    }

    #[test]
    fn test_expand_offset_axis() {
        let mut offsets = Vec::new();
        expand_offset_to_plane(4, 0, &mut offsets);

        assert_eq!(offsets.len(), 4);
        assert!(offsets.contains(&(4, 0)));
        assert!(offsets.contains(&(-4, 0)));
        assert!(offsets.contains(&(0, 4)));
        assert!(offsets.contains(&(0, -4)));
    }

    #[test]
    fn test_expand_offset_general() {
        let mut offsets = Vec::new();
        expand_offset_to_plane(3, 1, &mut offsets);

        assert_eq!(offsets.len(), 8);
        assert!(offsets.contains(&(3, 1)));
        assert!(offsets.contains(&(-3, 1)));
        assert!(offsets.contains(&(3, -1)));
        assert!(offsets.contains(&(-3, -1)));
        assert!(offsets.contains(&(1, 3)));
        assert!(offsets.contains(&(-1, 3)));
        assert!(offsets.contains(&(1, -3)));
        assert!(offsets.contains(&(-1, -3)));
    }

    #[test]
    fn test_zero_offset() {
        let mut offsets = Vec::new();
        expand_offset_to_plane(0, 0, &mut offsets);

        assert_eq!(offsets.len(), 1);
        assert!(offsets.contains(&(0, 0)));
    }

    #[test]
    #[should_panic(expected = "Unsupported k_squared value: 99")]
    fn test_get_offsets_unsupported() {
        get_offsets(99);
    }
}
