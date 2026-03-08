use bitvec::prelude::*;

use super::block_sieve::GaussInt;
use super::gaussian_gen::cornacchia;
use super::rational_sieve::SegmentedSieve as RationalSegmentedSieve;
use super::segmented_sieve::Strip;

const WHEEL_MOD: u64 = 10;
const WM: usize = WHEEL_MOD as usize;

fn build_coprime_table() -> [[bool; WM]; WM] {
    let mut table = [[false; WM]; WM];
    for a in 0..WM {
        for b in 0..WM {
            let parity_ok = (a + b) % 2 == 1;
            let sum = (2 * a + b) % 5;
            let diff = (2 * a + 5 * WM - b) % 5;
            table[a][b] = parity_ok && sum != 0 && diff != 0;
        }
    }
    table
}

fn coprime_columns_for_b_mod(table: &[[bool; WM]; WM], b_mod: usize) -> Vec<u8> {
    (0..WM as u8)
        .filter(|&a_mod| table[a_mod as usize][b_mod])
        .collect()
}

#[inline]
fn floor_div_i128(n: i128, d: i128) -> i128 {
    debug_assert!(d > 0);
    n.div_euclid(d)
}

#[inline]
fn ceil_div_i128(n: i128, d: i128) -> i128 {
    debug_assert!(d > 0);
    -((-n).div_euclid(d))
}

/// DonutBlockSieve: compressed-wheel strip sieve with Eratosthenes crossing-off.
pub struct DonutBlockSieve {
    norm_bound: u64,
    radius: u64,
    strip_height: u64,
    sieving_primes: Vec<GaussInt>,
    #[allow(dead_code)]
    coprime_table: [[bool; WM]; WM],
    coprime_cols_by_bmod: [Vec<u8>; WM],
    compressed_index: [[u8; WM]; WM],
    coprime_count_by_bmod: [usize; WM],
}

impl DonutBlockSieve {
    pub fn new(norm_bound: u64, strip_height: u64) -> Self {
        assert!(strip_height > 0, "strip_height must be > 0");
        let radius = (norm_bound as f64).sqrt() as u64;
        let rational_sieve = RationalSegmentedSieve::new();
        let rational_primes = rational_sieve.sieve(radius);
        let sieving_primes = Self::build_sieving_primes(&rational_primes, radius, norm_bound);

        let coprime_table = build_coprime_table();
        let mut coprime_cols_by_bmod: [Vec<u8>; WM] = Default::default();
        let mut coprime_count_by_bmod = [0usize; WM];
        for b_mod in 0..WM {
            coprime_cols_by_bmod[b_mod] = coprime_columns_for_b_mod(&coprime_table, b_mod);
            coprime_count_by_bmod[b_mod] = coprime_cols_by_bmod[b_mod].len();
        }

        let mut compressed_index = [[u8::MAX; WM]; WM];
        for b_mod in 0..WM {
            for (idx, &a_mod) in coprime_cols_by_bmod[b_mod].iter().enumerate() {
                compressed_index[a_mod as usize][b_mod] = idx as u8;
            }
        }

        Self {
            norm_bound,
            radius,
            strip_height,
            sieving_primes,
            coprime_table,
            coprime_cols_by_bmod,
            compressed_index,
            coprime_count_by_bmod,
        }
    }

    fn build_sieving_primes(
        rational_primes: &[u64],
        radius: u64,
        norm_bound: u64,
    ) -> Vec<GaussInt> {
        let mut primes = Vec::new();

        for &p in rational_primes {
            if p > radius {
                break;
            }

            if p == 2 {
                primes.push(GaussInt::new(1, 1));
            } else if p % 4 == 1 {
                let (a, b) = cornacchia(p);
                let g = GaussInt::new(a as i32, b as i32);
                primes.push(g);
                if a != b {
                    primes.push(g.flip());
                }
            } else if p % 4 == 3 && p.saturating_mul(p) <= norm_bound {
                primes.push(GaussInt::new(p as i32, 0));
            }
        }

        primes.sort_by(|g1, g2| {
            let n1 = g1.norm();
            let n2 = g2.norm();
            if n1 == n2 {
                g2.a.cmp(&g1.a)
            } else {
                n1.cmp(&n2)
            }
        });
        primes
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

    #[inline]
    fn compressed_width(&self, b_mod: usize) -> usize {
        let full_periods = (self.radius + 1) / WHEEL_MOD;
        let remainder = ((self.radius + 1) % WHEEL_MOD) as usize;
        let k = self.coprime_count_by_bmod[b_mod];
        let mut w = (full_periods as usize) * k;
        for &a_mod in &self.coprime_cols_by_bmod[b_mod] {
            if (a_mod as usize) < remainder {
                w += 1;
            }
        }
        w
    }

    #[inline]
    fn expand_col(&self, compressed_idx: usize, b_mod: usize) -> u64 {
        let k = self.coprime_count_by_bmod[b_mod];
        if k == 0 {
            return 0;
        }
        let period = compressed_idx / k;
        let within = compressed_idx % k;
        let a_mod = self.coprime_cols_by_bmod[b_mod][within] as u64;
        period as u64 * WHEEL_MOD + a_mod
    }

    #[inline]
    fn norm_in_bound(&self, a: u64, b: u64) -> bool {
        (a as u128) * (a as u128) + (b as u128) * (b as u128) <= self.norm_bound as u128
    }

    #[inline]
    fn set_compressed(
        &self,
        compressed: &mut BitVec,
        row_offsets: &[usize],
        row_widths: &[usize],
        b_start: u64,
        a: u64,
        b: u64,
        value: bool,
    ) {
        if a > self.radius || b < b_start {
            return;
        }
        let row = (b - b_start) as usize;
        if row >= row_widths.len() {
            return;
        }
        let b_mod = (b % WHEEL_MOD) as usize;
        if let Some(ci) = self.compressed_col_index(a, b_mod) {
            if ci < row_widths[row] {
                let idx = row_offsets[row] + ci;
                if idx < compressed.len() {
                    compressed.set(idx, value);
                }
            }
        }
    }

    fn cross_off_multiples(
        &self,
        compressed: &mut BitVec,
        row_offsets: &[usize],
        row_widths: &[usize],
        b_start: u64,
        b_end: u64,
        g: GaussInt,
    ) {
        let a = g.a as i128;
        let b = g.b as i128;
        if a <= 0 || b < 0 || b_start >= b_end {
            return;
        }

        let n = a * a + b * b;
        let x0 = 0i128;
        let x1 = self.radius as i128;
        let y0 = b_start as i128;
        let y1 = (b_end - 1) as i128;

        let (mut c, c_upper) = if b != 0 {
            (
                ceil_div_i128(a * x0 + b * y0, n),
                floor_div_i128(a * x1 + b * y1, n),
            )
        } else {
            (ceil_div_i128(x0, a), floor_div_i128(x1, a))
        };

        while c <= c_upper {
            let (mut d, d_upper) = if b != 0 {
                let d_low = ceil_div_i128(a * c - x1, b).max(ceil_div_i128(y0 - b * c, a));
                let d_high = floor_div_i128(a * c - x0, b).min(floor_div_i128(y1 - b * c, a));
                (d_low, d_high)
            } else {
                (ceil_div_i128(y0, a), floor_div_i128(y1, a))
            };

            let mut u = a * c - b * d;
            let mut v = b * c + a * d;
            while d <= d_upper {
                if !((c == 1 && d == 0) || (c == 0 && d == 1)) && u >= 0 && v >= y0 && v <= y1 {
                    let uu = u as u64;
                    let vv = v as u64;
                    if uu <= self.radius && uu >= vv && self.norm_in_bound(uu, vv) {
                        let row = (vv - b_start) as usize;
                        if row < row_widths.len() {
                            let b_mod = (vv % WHEEL_MOD) as usize;
                            if let Some(ci) = self.compressed_col_index(uu, b_mod) {
                                if ci < row_widths[row] {
                                    let idx = row_offsets[row] + ci;
                                    if idx < compressed.len() {
                                        compressed.set(idx, false);
                                    }
                                }
                            }
                        }
                    }
                }

                u -= b;
                v += a;
                d += 1;
            }
            c += 1;
        }
    }

    pub fn generate_strip(&self, b_start: u64) -> Strip {
        let max_b = self.max_b();
        let b_end = (b_start + self.strip_height).min(max_b + 1);
        let width = self.radius + 1;
        let rows = (b_end - b_start) as usize;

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

        // Start from all in-circle octant points in coprime residue classes.
        let mut compressed = bitvec![0; total_compressed];
        for row in 0..rows {
            let b = b_start + row as u64;
            let b_mod = (b % WHEEL_MOD) as usize;
            let base = row_offsets[row];
            let cw = row_widths[row];
            for ci in 0..cw {
                let a = self.expand_col(ci, b_mod);
                if a <= self.radius && a >= b && self.norm_in_bound(a, b) {
                    compressed.set(base + ci, true);
                }
            }
        }

        // 1+0i is a unit, never prime.
        if b_start == 0 {
            self.set_compressed(
                &mut compressed,
                &row_offsets,
                &row_widths,
                b_start,
                1,
                0,
                false,
            );
        }

        for &g in &self.sieving_primes {
            let n = g.norm();
            if n == 2 || n == 5 {
                continue;
            }
            self.cross_off_multiples(
                &mut compressed,
                &row_offsets,
                &row_widths,
                b_start,
                b_end,
                g,
            );
        }

        // Restore sieving primes themselves if they are represented in this strip.
        for &g in &self.sieving_primes {
            if g.a < 0 || g.b < 0 {
                continue;
            }
            let a = g.a as u64;
            let b = g.b as u64;
            if b >= b_start && b < b_end && a <= self.radius && a >= b && self.norm_in_bound(a, b) {
                self.set_compressed(
                    &mut compressed,
                    &row_offsets,
                    &row_widths,
                    b_start,
                    a,
                    b,
                    true,
                );
            }
        }

        let num_bits = rows * (width as usize);
        let full_primes = bitvec![0; num_bits];
        let mut strip = Strip {
            b_start,
            b_end,
            width,
            primes: full_primes,
        };

        for row in 0..rows {
            let b = b_start + row as u64;
            let b_mod = (b % WHEEL_MOD) as usize;
            let base = row_offsets[row];
            let cw = row_widths[row];
            for ci in 0..cw {
                if compressed[base + ci] {
                    let a = self.expand_col(ci, b_mod);
                    if a >= b && a < width && self.norm_in_bound(a, b) {
                        strip.set_prime(a, b);
                    }
                }
            }
        }

        // Wheel primes live in non-coprime residue classes and need explicit insertion.
        if self.norm_bound >= 2 && b_start <= 1 && 1 < b_end {
            strip.set_prime(1, 1);
        }
        if self.norm_bound >= 5 && b_start <= 1 && 1 < b_end && 2 <= self.radius {
            strip.set_prime(2, 1);
        }

        strip
    }

    pub fn iter_strips(&self) -> DonutBlockStripIterator<'_> {
        DonutBlockStripIterator {
            sieve: self,
            current_b: 0,
        }
    }
}

pub struct DonutBlockStripIterator<'a> {
    sieve: &'a DonutBlockSieve,
    current_b: u64,
}

impl<'a> Iterator for DonutBlockStripIterator<'a> {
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
    use crate::compute::segmented_sieve::StripSieve;

    #[test]
    fn test_donut_block_matches_strip_small() {
        let norm_bound = 10_000u64;
        let strip_height = 20u64;
        let strip_sieve = StripSieve::new(norm_bound, strip_height);
        let donut_block = DonutBlockSieve::new(norm_bound, strip_height);

        for (expected, actual) in strip_sieve.iter_strips().zip(donut_block.iter_strips()) {
            assert_eq!(expected.b_start, actual.b_start);
            assert_eq!(expected.b_end, actual.b_end);
            assert_eq!(expected.width, actual.width);
            assert_eq!(expected.primes, actual.primes);
        }
    }

    #[test]
    fn test_units_and_wheel_primes() {
        let sieve = DonutBlockSieve::new(100, 10);
        let strip = sieve.generate_strip(0);

        assert!(!strip.is_prime(1, 0));
        assert!(strip.is_prime(1, 1));
        assert!(strip.is_prime(2, 1));
    }
}
