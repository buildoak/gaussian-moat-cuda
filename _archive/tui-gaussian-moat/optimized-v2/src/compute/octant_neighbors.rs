/// Precomputed octant neighbor table for interior-point optimization.
///
/// For "deep interior" octant points (`b > margin`, `a - b > margin`), the D4
/// symmetry expansion can be eliminated entirely: full-plane offsets serve
/// directly as octant-coordinate offsets.
///
/// Mathematical sketch:
/// For interior `(a, b)` with `b > 2*ceil(k)` and `a-b > 2*ceil(k)`, and any
/// offset `(dx, dy)` with `|dx|,|dy| <= ceil(k)`:
/// - `a + dx > 0`
/// - `b + dy > 0`
/// - `(a + dx) - (b + dy) = (a - b) + (dx - dy) > 0` because `|dx-dy| <= 2*ceil(k)`
///
/// So `(a + dx, b + dy)` is already canonical octant form (`na > nb >= 0`).
pub struct OctantNeighborTable {
    /// Same-parity offsets for direct octant application on interior points.
    pub interior_offsets_same: Vec<(i32, i32)>,

    /// Cross-parity offsets (used for origin prime connection logic).
    pub interior_offsets_cross: Vec<(i32, i32)>,

    /// Full-plane offsets for boundary fallback.
    pub full_offsets_same: Vec<(i32, i32)>,
    pub full_offsets_cross: Vec<(i32, i32)>,

    /// `margin = 2 * ceil(k)`. Points with `b <= margin` or `a-b <= margin`
    /// are treated as boundary points.
    pub margin: u64,
}

impl OctantNeighborTable {
    pub fn new(k: f64) -> Self {
        let k_sq = (k * k) as i64;
        let k_int = k.ceil() as i32;
        let margin = 2 * k.ceil() as u64;

        let mut same = Vec::new();
        let mut cross = Vec::new();
        for dx in -k_int..=k_int {
            for dy in -k_int..=k_int {
                if dx == 0 && dy == 0 {
                    continue;
                }
                let dist_sq = (dx as i64) * (dx as i64) + (dy as i64) * (dy as i64);
                if dist_sq > k_sq {
                    continue;
                }
                if dx.abs() % 2 == dy.abs() % 2 {
                    same.push((dx, dy));
                } else {
                    cross.push((dx, dy));
                }
            }
        }

        Self {
            interior_offsets_same: same.clone(),
            interior_offsets_cross: cross.clone(),
            full_offsets_same: same,
            full_offsets_cross: cross,
            margin,
        }
    }

    #[inline(always)]
    pub fn is_interior(&self, a: u64, b: u64) -> bool {
        a > b && b > self.margin && (a - b) > self.margin
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_octant_table_k2() {
        let table = OctantNeighborTable::new(2.0);
        assert_eq!(table.margin, 4);
        // k=2 same-parity nonzero offsets:
        // (0,2),(0,-2),(2,0),(-2,0),(1,1),(1,-1),(-1,1),(-1,-1)
        assert_eq!(table.interior_offsets_same.len(), 8);
    }

    #[test]
    fn test_interior_classification() {
        let table = OctantNeighborTable::new(2.0);
        assert!(!table.is_interior(5, 4)); // a-b = 1 <= 4
        assert!(!table.is_interior(10, 3)); // b=3 <= 4
        assert!(table.is_interior(15, 5)); // b=5 > 4, a-b=10 > 4
    }

    #[test]
    fn test_interior_equivalence() {
        let table = OctantNeighborTable::new(3.0);

        for &(a, b) in &[(100_u64, 50_u64), (200, 150), (500, 300), (1000, 7)] {
            if !table.is_interior(a, b) {
                continue;
            }

            let mut d4_neighbors: Vec<(u64, u64)> = Vec::new();
            let images = d4_images_test(a as i64, b as i64);
            for &(ix, iy) in &images {
                for &(dx, dy) in &table.full_offsets_same {
                    let nx = ix + dx as i64;
                    let ny = iy + dy as i64;
                    let (mut ca, mut cb) = (nx.unsigned_abs(), ny.unsigned_abs());
                    if ca < cb {
                        std::mem::swap(&mut ca, &mut cb);
                    }
                    if ca == 0 {
                        continue;
                    }
                    d4_neighbors.push((ca, cb));
                }
            }
            d4_neighbors.sort();
            d4_neighbors.dedup();

            let mut direct_neighbors: Vec<(u64, u64)> = Vec::new();
            for &(dx, dy) in &table.interior_offsets_same {
                let na = a as i64 + dx as i64;
                let nb = b as i64 + dy as i64;
                if na > 0 && nb >= 0 && na >= nb {
                    direct_neighbors.push((na as u64, nb as u64));
                }
            }
            direct_neighbors.sort();
            direct_neighbors.dedup();

            assert_eq!(
                d4_neighbors,
                direct_neighbors,
                "Mismatch at ({}, {}): D4 has {} neighbors, direct has {}",
                a,
                b,
                d4_neighbors.len(),
                direct_neighbors.len()
            );
        }
    }
}

#[cfg(test)]
fn d4_images_test(a: i64, b: i64) -> Vec<(i64, i64)> {
    if b == 0 {
        vec![(a, 0), (-a, 0), (0, a), (0, -a)]
    } else if a == b {
        vec![(a, a), (-a, a), (a, -a), (-a, -a)]
    } else {
        vec![
            (a, b),
            (-a, b),
            (a, -b),
            (-a, -b),
            (b, a),
            (-b, a),
            (b, -a),
            (-b, -a),
        ]
    }
}
