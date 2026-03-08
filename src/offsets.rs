#[derive(Debug, Clone, PartialEq, Eq)]
pub struct OffsetTable {
    pub same_parity: Vec<(i32, i32)>,
    pub cross_parity: Vec<(i32, i32)>,
}

pub fn compute_offsets(jump_size: f64) -> OffsetTable {
    assert!(jump_size > 0.0, "jump_size must be positive");

    let mut same_parity = Vec::new();
    let mut cross_parity = Vec::new();

    let start = -(jump_size.floor() as i32);
    let end = jump_size.ceil() as i32;
    let jump_sq = jump_size * jump_size;

    for u in start..end {
        for v in start..end {
            if u == 0 && v == 0 {
                continue;
            }

            let dist_sq = (u as i64 * u as i64 + v as i64 * v as i64) as f64;
            if dist_sq > jump_sq {
                continue;
            }

            if (u.abs() % 2) == (v.abs() % 2) {
                same_parity.push((u, v));
            } else {
                cross_parity.push((u, v));
            }
        }
    }

    OffsetTable {
        same_parity,
        cross_parity,
    }
}

#[cfg(test)]
mod tests {
    use super::compute_offsets;

    #[test]
    fn offsets_for_k2_4_match_expected_same_parity_count() {
        let jump_size = (4.0f64).sqrt() - 1e-9;
        let table = compute_offsets(jump_size);
        assert_eq!(table.same_parity.len(), 4);
    }

    #[test]
    fn offsets_for_k2_36_match_expected_same_parity_count() {
        let jump_size = (36.0f64).sqrt() + 1e-3;
        let table = compute_offsets(jump_size);
        assert_eq!(table.same_parity.len(), 60);
    }
}
