use bitvec::prelude::*;

use super::gaussian_gen::cornacchia;
use super::rational_sieve::SegmentedSieve as RationalSegmentedSieve;
use super::segmented_sieve::Strip;

/// Wheel modulus period in (a, b) coordinates.
const WHEEL_MOD: u64 = 10;
const WM: usize = WHEEL_MOD as usize;

/// Precompute the 10x10 coprime table.
///
/// A Gaussian integer a+bi is coprime to the wheel primes (1+i)(2+i)(2-i) iff:
///   - a + b is odd          (coprime to 1+i, norm 2)
///   - (2a + b) mod 5 != 0   (coprime to 2+i, norm 5)
///   - (2a - b) mod 5 != 0   (coprime to 2-i, norm 5)
///
/// These conditions are periodic with period 10 in both a and b.
/// Returns a 10x10 table indexed by [a % 10][b % 10].
fn build_coprime_table() -> [[bool; WM]; WM] {
    let mut table = [[false; WM]; WM];
    for a in 0..WM {
        for b in 0..WM {
            let parity_ok = (a + b) % 2 == 1;
            let sum = (2 * a + b) % 5;
            // For difference, ensure non-negative: (2a - b) mod 5
            // = (2a + 5*ceil - b) mod 5 for any multiple of 5 making it positive
            let diff = (2 * a + 5 * WM - b) % 5;
            table[a][b] = parity_ok && sum != 0 && diff != 0;
        }
    }
    table
}

/// Count coprime residues for a given b_mod value.
fn coprime_columns_for_b_mod(table: &[[bool; WM]; WM], b_mod: usize) -> Vec<u8> {
    (0..WM as u8)
        .filter(|&a_mod| table[a_mod as usize][b_mod])
        .collect()
}

/// DonutSieve: Gaussian prime sieve using wheel factorization on Z[i] residue classes.
///
/// **Algorithm:**
/// Uses the Cornacchia-based enumeration (same mathematical approach as StripSieve)
/// but with a compressed internal representation that only allocates bits for
/// positions in coprime residue classes mod 10.
///
/// Out of 100 residue classes, only 32 are coprime to (1+i)(2+i)(2-i),
/// giving ~68% memory reduction. The output Strip is bit-identical to StripSieve.
///
/// Special handling for "wheel primes" themselves (1+i at (1,1) and 2+i at (2,1))
/// which land in non-coprime residue classes but are genuinely prime.
pub struct DonutSieve {
    rational_primes: Vec<u64>,
    norm_bound: u64,
    radius: u64,
    strip_height: u64,
    /// 10x10 coprime residue table: [a%10][b%10] -> can be Gaussian prime.
    /// Used by is_coprime_class() for point queries and by tests.
    #[allow(dead_code)]
    coprime_table: [[bool; WM]; WM],
    /// For each b_mod in [0,10): the list of coprime a_mod values.
    coprime_cols_by_bmod: [Vec<u8>; WM],
    /// For each (a_mod, b_mod): index into the per-row compressed array, or u8::MAX if not coprime.
    compressed_index: [[u8; WM]; WM],
    /// Number of coprime residues per row (same for all rows with the same b_mod)
    coprime_count_by_bmod: [usize; WM],
}

impl DonutSieve {
    pub fn new(norm_bound: u64, strip_height: u64) -> Self {
        assert!(strip_height > 0, "strip_height must be > 0");
        let radius = (norm_bound as f64).sqrt() as u64;
        let sieve = RationalSegmentedSieve::new();
        let rational_primes = sieve.sieve(norm_bound);
        let coprime_table = build_coprime_table();

        // Build per-b_mod coprime column lists
        let mut coprime_cols_by_bmod: [Vec<u8>; WM] = Default::default();
        let mut coprime_count_by_bmod = [0usize; WM];
        for b_mod in 0..WM {
            coprime_cols_by_bmod[b_mod] = coprime_columns_for_b_mod(&coprime_table, b_mod);
            coprime_count_by_bmod[b_mod] = coprime_cols_by_bmod[b_mod].len();
        }

        // Build compressed index lookup: for each (a_mod, b_mod), what's the index
        // within the coprime columns for that b_mod? u8::MAX = not coprime.
        let mut compressed_index = [[u8::MAX; WM]; WM];
        for b_mod in 0..WM {
            for (idx, &a_mod) in coprime_cols_by_bmod[b_mod].iter().enumerate() {
                compressed_index[a_mod as usize][b_mod] = idx as u8;
            }
        }

        Self {
            rational_primes,
            norm_bound,
            radius,
            strip_height,
            coprime_table,
            coprime_cols_by_bmod,
            compressed_index,
            coprime_count_by_bmod,
        }
    }

    pub fn radius(&self) -> u64 {
        self.radius
    }

    pub fn norm_bound(&self) -> u64 {
        self.norm_bound
    }

    pub fn strip_height(&self) -> u64 {
        self.strip_height
    }

    pub fn max_b(&self) -> u64 {
        ((self.norm_bound as f64 / 2.0).sqrt()) as u64
    }

    pub fn strip_count(&self) -> u64 {
        let max_b = self.max_b();
        (max_b + self.strip_height) / self.strip_height
    }

    /// Check if position (a, b) is in a coprime residue class.
    #[inline]
    #[allow(dead_code)]
    fn is_coprime_class(&self, a: u64, b: u64) -> bool {
        self.coprime_table[(a % WHEEL_MOD) as usize][(b % WHEEL_MOD) as usize]
    }

    /// Compute compressed index for position (a, b) within a row.
    ///
    /// Returns the offset into the compressed per-row bitvec for position a,
    /// given that this row has b_mod = b % 10.
    ///
    /// The compressed layout for a row with b_mod:
    /// For each wheel period [0..10), [10..20), ..., there are K coprime columns
    /// (where K = coprime_count_by_bmod[b_mod]).
    /// Position a maps to: (a / 10) * K + compressed_index[a%10][b_mod]
    ///
    /// Returns None if (a, b) is not in a coprime class.
    #[inline]
    fn compressed_col_index(&self, a: u64, b_mod: usize) -> Option<usize> {
        let a_mod = (a % WHEEL_MOD) as usize;
        let idx = self.compressed_index[a_mod][b_mod];
        if idx == u8::MAX {
            return None;
        }
        let period = (a / WHEEL_MOD) as usize;
        let k = self.coprime_count_by_bmod[b_mod];
        Some(period * k + idx as usize)
    }

    /// Compute the compressed width for a row with the given b_mod.
    /// This is the number of coprime positions in [0, self.radius].
    #[inline]
    fn compressed_width(&self, b_mod: usize) -> usize {
        let full_periods = (self.radius + 1) / WHEEL_MOD;
        let remainder = ((self.radius + 1) % WHEEL_MOD) as usize;
        let k = self.coprime_count_by_bmod[b_mod];
        let mut w = (full_periods as usize) * k;
        // Count coprime positions in the partial last period
        for &a_mod in &self.coprime_cols_by_bmod[b_mod] {
            if (a_mod as usize) < remainder {
                w += 1;
            }
        }
        w
    }

    /// Expand compressed column index back to real column index a.
    #[inline]
    fn expand_col(&self, compressed_idx: usize, b_mod: usize) -> u64 {
        let k = self.coprime_count_by_bmod[b_mod];
        if k == 0 {
            return 0; // shouldn't happen
        }
        let period = compressed_idx / k;
        let within = compressed_idx % k;
        let a_mod = self.coprime_cols_by_bmod[b_mod][within] as u64;
        period as u64 * WHEEL_MOD + a_mod
    }

    /// Generate a single strip starting at b_start.
    /// Output is bit-compatible with StripSieve::generate_strip.
    ///
    /// Uses compressed (donut) internal representation:
    /// - Allocates only bits for coprime residue classes (~32% of full strip)
    /// - Places primes in compressed space
    /// - Expands to full Strip format for output
    pub fn generate_strip(&self, b_start: u64) -> Strip {
        let max_b = self.max_b();
        let b_end = (b_start + self.strip_height).min(max_b + 1);
        let width = self.radius + 1;
        let rows = (b_end - b_start) as usize;

        // Compute compressed layout: per-row widths and offsets
        let mut row_offsets = Vec::with_capacity(rows + 1);
        let mut row_widths = Vec::with_capacity(rows);
        let mut total_compressed = 0usize;
        for row in 0..rows {
            let b = b_start + row as u64;
            let b_mod = (b % WHEEL_MOD) as usize;
            let cw = self.compressed_width(b_mod);
            row_offsets.push(total_compressed);
            row_widths.push(cw);
            total_compressed += cw;
        }
        row_offsets.push(total_compressed);

        // Allocate compressed bitvec (~32% of full size)
        let mut compressed = bitvec![0; total_compressed];

        // Track which non-coprime positions need special handling
        // (the wheel primes themselves: 1+i at (1,1) and 2+i at (2,1))
        let mut special_primes: Vec<(u64, u64)> = Vec::new();

        // Place primes in compressed space
        for &p in &self.rational_primes {
            if p > self.norm_bound {
                break;
            }

            if p == 2 {
                // Ramified: 1+i → (1,1). Not in coprime class (1+1=2 even).
                if b_start <= 1 && 1 < b_end {
                    special_primes.push((1, 1));
                }
            } else if p % 4 == 3 {
                // Inert: p → (p, 0)
                if b_start == 0 && p <= self.radius {
                    let a = p;
                    let b = 0u64;
                    let b_mod = (b % WHEEL_MOD) as usize;
                    let b_row = (b - b_start) as usize;
                    if let Some(ci) = self.compressed_col_index(a, b_mod) {
                        if ci < row_widths[b_row] {
                            let offset = row_offsets[b_row] + ci;
                            if offset < compressed.len() {
                                compressed.set(offset, true);
                            }
                        }
                    } else {
                        // Inert prime in non-coprime class (shouldn't happen for p>5, p≡3 mod 4)
                        special_primes.push((a, b));
                    }
                }
            } else if p % 4 == 1 {
                let (a, b) = cornacchia(p);
                if b >= b_start && b < b_end && a <= self.radius {
                    let b_mod = (b % WHEEL_MOD) as usize;
                    let b_row = (b - b_start) as usize;
                    if let Some(ci) = self.compressed_col_index(a, b_mod) {
                        if ci < row_widths[b_row] {
                            let offset = row_offsets[b_row] + ci;
                            if offset < compressed.len() {
                                compressed.set(offset, true);
                            }
                        }
                    } else {
                        // Split prime in non-coprime class: this is p=5 → (2,1)
                        // where 2+1=3 odd ✓ but 2*2+1=5 ≡ 0 mod 5 ✗
                        special_primes.push((a, b));
                    }
                }
            }
        }

        // Expand compressed representation to full Strip
        let num_bits = rows * (width as usize);
        let full_primes = bitvec![0; num_bits];
        let mut strip = Strip {
            b_start,
            b_end,
            width,
            primes: full_primes,
        };

        // Expand coprime positions from compressed bitvec
        for row in 0..rows {
            let b = b_start + row as u64;
            let b_mod = (b % WHEEL_MOD) as usize;
            let base = row_offsets[row];
            let cw = row_widths[row];
            for ci in 0..cw {
                if compressed[base + ci] {
                    let a = self.expand_col(ci, b_mod);
                    if a >= b && a < width {
                        strip.set_prime(a, b);
                    }
                }
            }
        }

        // Place special primes (wheel primes that are in non-coprime classes)
        for (a, b) in special_primes {
            strip.set_prime(a, b);
        }

        strip
    }

    pub fn iter_strips(&self) -> DonutStripIterator<'_> {
        DonutStripIterator {
            sieve: self,
            current_b: 0,
        }
    }
}

pub struct DonutStripIterator<'a> {
    sieve: &'a DonutSieve,
    current_b: u64,
}

impl<'a> Iterator for DonutStripIterator<'a> {
    type Item = Strip;

    fn next(&mut self) -> Option<Self::Item> {
        if self.current_b > self.sieve.max_b() {
            return None;
        }

        let strip = self.sieve.generate_strip(self.current_b);
        self.current_b += self.sieve.strip_height;
        Some(strip)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_coprime_table_count() {
        let table = build_coprime_table();
        let count: usize = table.iter().flatten().filter(|&&v| v).count();
        assert_eq!(
            count, 32,
            "Expected 32 coprime residue classes, got {count}"
        );
    }

    #[test]
    fn test_coprime_table_specific() {
        let table = build_coprime_table();
        // (1,0): 1+0=1 odd ✓, 2+0=2 mod5≠0 ✓, 2-0=2 mod5≠0 ✓ → coprime
        assert!(table[1][0]);
        // (1,1): 1+1=2 even → not coprime (divisible by 1+i)
        assert!(!table[1][1]);
        // (2,1): 2+1=3 odd ✓, 4+1=5 mod5=0 → not coprime (divisible by 2+i)
        assert!(!table[2][1]);
        // (3,0): 3+0=3 odd ✓, 6 mod5=1≠0 ✓, 6 mod5=1≠0 ✓ → coprime
        assert!(table[3][0]);
        // (0,0): 0+0=0 even → not coprime
        assert!(!table[0][0]);
    }

    #[test]
    fn test_compressed_roundtrip() {
        let ds = DonutSieve::new(10_000, 10);
        // Test that expand_col is the inverse of compressed_col_index
        for b_mod in 0..WM {
            let cw = ds.compressed_width(b_mod);
            for ci in 0..cw {
                let a = ds.expand_col(ci, b_mod);
                if a <= ds.radius {
                    let ci2 = ds.compressed_col_index(a, b_mod);
                    assert_eq!(
                        ci2,
                        Some(ci),
                        "Roundtrip failed for b_mod={b_mod}, ci={ci}, a={a}"
                    );
                }
            }
        }
    }

    #[test]
    fn test_donut_matches_strip_small() {
        use super::super::segmented_sieve::StripSieve;
        let norm_bound = 1_000u64;
        let strip_height = 10;

        let strip_sieve = StripSieve::new(norm_bound, strip_height);
        let donut_sieve = DonutSieve::new(norm_bound, strip_height);

        for (s_strip, d_strip) in strip_sieve.iter_strips().zip(donut_sieve.iter_strips()) {
            assert_eq!(s_strip.b_start, d_strip.b_start);
            assert_eq!(s_strip.b_end, d_strip.b_end);
            assert_eq!(s_strip.width, d_strip.width);
            assert_eq!(
                s_strip.primes, d_strip.primes,
                "Mismatch at b_start={}",
                s_strip.b_start
            );
        }
    }
}
