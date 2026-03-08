#[derive(Clone, Debug, PartialEq, Eq)]
pub struct RectBitmap {
    pub width: usize,
    pub height: usize,
    pub words_per_row: usize,
    pub data: Vec<u64>,
}

impl RectBitmap {
    pub fn new(width: usize, height: usize) -> Self {
        let words_per_row = width.saturating_add(63) / 64;
        let words = words_per_row.saturating_mul(height);
        Self {
            width,
            height,
            words_per_row,
            data: vec![0; words],
        }
    }

    #[inline]
    pub fn set(&mut self, a: usize, b: usize) {
        assert!(
            a < self.width,
            "column out of bounds: {a} >= {}",
            self.width
        );
        assert!(b < self.height, "row out of bounds: {b} >= {}", self.height);
        let idx = b * self.words_per_row + (a / 64);
        self.data[idx] |= 1u64 << (a % 64);
    }

    #[inline]
    pub fn get(&self, a: usize, b: usize) -> bool {
        if a >= self.width || b >= self.height {
            return false;
        }
        let idx = b * self.words_per_row + (a / 64);
        (self.data[idx] & (1u64 << (a % 64))) != 0
    }

    pub fn clear(&mut self) {
        self.data.fill(0);
    }

    #[inline]
    fn last_word_mask(&self) -> u64 {
        let rem = self.width % 64;
        if rem == 0 {
            u64::MAX
        } else {
            (1u64 << rem) - 1
        }
    }

    #[inline]
    fn shifted_word(src_row: &[u64], out_word: usize, da: i32) -> u64 {
        if da == 0 {
            return src_row[out_word];
        }

        if da > 0 {
            let shift = da as usize;
            let word_shift = shift / 64;
            let bit_shift = shift % 64;
            let base = out_word + word_shift;

            if base >= src_row.len() {
                return 0;
            }

            if bit_shift == 0 {
                src_row[base]
            } else {
                let lo = src_row[base] >> bit_shift;
                let hi = if base + 1 < src_row.len() {
                    src_row[base + 1] << (64 - bit_shift)
                } else {
                    0
                };
                lo | hi
            }
        } else {
            let shift = (-da) as usize;
            let word_shift = shift / 64;
            let bit_shift = shift % 64;

            if out_word < word_shift {
                return 0;
            }

            let base = out_word - word_shift;
            if bit_shift == 0 {
                src_row[base]
            } else {
                let hi = src_row[base] << bit_shift;
                let lo = if base > 0 {
                    src_row[base - 1] >> (64 - bit_shift)
                } else {
                    0
                };
                hi | lo
            }
        }
    }

    pub fn shift_and(&self, da: i32, db: i32) -> RectBitmap {
        let mut out = RectBitmap::new(self.width, self.height);
        if self.width == 0 || self.height == 0 {
            return out;
        }

        if (da as i64).unsigned_abs() as usize >= self.width
            || (db as i64).unsigned_abs() as usize >= self.height
        {
            return out;
        }

        let last_mask = self.last_word_mask();
        for b in 0..self.height {
            let src_b = b as i64 + db as i64;
            if src_b < 0 || src_b >= self.height as i64 {
                continue;
            }

            let row_start = b * self.words_per_row;
            let src_start = (src_b as usize) * self.words_per_row;

            let row = &self.data[row_start..row_start + self.words_per_row];
            let src = &self.data[src_start..src_start + self.words_per_row];
            let out_row = &mut out.data[row_start..row_start + self.words_per_row];

            for w in 0..self.words_per_row {
                let shifted = Self::shifted_word(src, w, da);
                out_row[w] = row[w] & shifted;
            }

            out_row[self.words_per_row - 1] &= last_mask;
        }

        out
    }

    pub fn iter_set_bits(&self) -> RectBitmapSetBitsIter<'_> {
        RectBitmapSetBitsIter::new(self)
    }

    pub fn popcount(&self) -> usize {
        if self.words_per_row == 0 || self.height == 0 {
            return 0;
        }

        let mut total = 0usize;
        let last_mask = self.last_word_mask();
        for b in 0..self.height {
            let row_start = b * self.words_per_row;
            for w in 0..self.words_per_row {
                let mut word = self.data[row_start + w];
                if w + 1 == self.words_per_row {
                    word &= last_mask;
                }
                total += word.count_ones() as usize;
            }
        }
        total
    }

    pub fn and_with(&mut self, other: &RectBitmap) {
        assert_eq!(
            (self.width, self.height, self.words_per_row),
            (other.width, other.height, other.words_per_row),
            "bitmap shape mismatch"
        );

        for (lhs, rhs) in self.data.iter_mut().zip(other.data.iter()) {
            *lhs &= *rhs;
        }
        self.clear_padding_bits();
    }

    pub fn or_with(&mut self, other: &RectBitmap) {
        assert_eq!(
            (self.width, self.height, self.words_per_row),
            (other.width, other.height, other.words_per_row),
            "bitmap shape mismatch"
        );

        for (lhs, rhs) in self.data.iter_mut().zip(other.data.iter()) {
            *lhs |= *rhs;
        }
        self.clear_padding_bits();
    }

    #[inline]
    fn clear_padding_bits(&mut self) {
        if self.width == 0 || self.height == 0 || self.words_per_row == 0 {
            return;
        }
        let last_mask = self.last_word_mask();
        if last_mask == u64::MAX {
            return;
        }
        let last_word = self.words_per_row - 1;
        for b in 0..self.height {
            let idx = b * self.words_per_row + last_word;
            self.data[idx] &= last_mask;
        }
    }
}

pub struct RectBitmapSetBitsIter<'a> {
    bitmap: &'a RectBitmap,
    row: usize,
    next_word: usize,
    current_word_base: usize,
    current_bits: u64,
}

impl<'a> RectBitmapSetBitsIter<'a> {
    fn new(bitmap: &'a RectBitmap) -> Self {
        Self {
            bitmap,
            row: 0,
            next_word: 0,
            current_word_base: 0,
            current_bits: 0,
        }
    }
}

impl Iterator for RectBitmapSetBitsIter<'_> {
    type Item = (usize, usize);

    fn next(&mut self) -> Option<Self::Item> {
        loop {
            if self.row >= self.bitmap.height {
                return None;
            }

            if self.current_bits != 0 {
                let bit = self.current_bits.trailing_zeros() as usize;
                self.current_bits &= self.current_bits - 1;
                let a = self.current_word_base + bit;
                if a < self.bitmap.width {
                    return Some((a, self.row));
                }
                continue;
            }

            if self.next_word >= self.bitmap.words_per_row {
                self.row += 1;
                self.next_word = 0;
                continue;
            }

            let word_idx = self.row * self.bitmap.words_per_row + self.next_word;
            self.current_word_base = self.next_word * 64;
            self.current_bits = self.bitmap.data[word_idx];
            if self.next_word + 1 == self.bitmap.words_per_row {
                self.current_bits &= self.bitmap.last_word_mask();
            }
            self.next_word += 1;
        }
    }
}

#[cfg(test)]
mod tests {
    use super::RectBitmap;

    fn collect_bits(bitmap: &RectBitmap) -> Vec<(usize, usize)> {
        bitmap.iter_set_bits().collect()
    }

    #[test]
    fn basic_set_get() {
        let mut bitmap = RectBitmap::new(10, 4);
        bitmap.set(0, 0);
        bitmap.set(9, 3);

        assert!(bitmap.get(0, 0));
        assert!(bitmap.get(9, 3));
        assert!(!bitmap.get(8, 3));
        assert!(!bitmap.get(10, 0));
        assert!(!bitmap.get(0, 4));

        bitmap.clear();
        assert_eq!(bitmap.popcount(), 0);
    }

    #[test]
    fn shift_and_zero_zero_is_identity() {
        let mut bitmap = RectBitmap::new(8, 3);
        bitmap.set(0, 0);
        bitmap.set(3, 1);
        bitmap.set(7, 2);

        let out = bitmap.shift_and(0, 0);
        assert_eq!(collect_bits(&out), collect_bits(&bitmap));
        assert_eq!(out.popcount(), bitmap.popcount());
    }

    #[test]
    fn shift_and_positive_da_only() {
        let mut bitmap = RectBitmap::new(8, 1);
        bitmap.set(1, 0);
        bitmap.set(3, 0);
        bitmap.set(5, 0);

        let out = bitmap.shift_and(2, 0);
        assert_eq!(collect_bits(&out), vec![(1, 0), (3, 0)]);
    }

    #[test]
    fn shift_and_positive_db_only() {
        let mut bitmap = RectBitmap::new(4, 5);
        bitmap.set(2, 0);
        bitmap.set(2, 1);
        bitmap.set(2, 3);

        let out = bitmap.shift_and(0, 1);
        assert_eq!(collect_bits(&out), vec![(2, 0)]);
    }

    #[test]
    fn shift_and_negative_da_negative_db() {
        let mut bitmap = RectBitmap::new(4, 4);
        bitmap.set(0, 0);
        bitmap.set(1, 1);
        bitmap.set(2, 2);
        bitmap.set(3, 3);

        let out = bitmap.shift_and(-1, -1);
        assert_eq!(collect_bits(&out), vec![(1, 1), (2, 2), (3, 3)]);
    }

    #[test]
    fn shift_and_combined_da_db() {
        let mut bitmap = RectBitmap::new(6, 5);
        bitmap.set(0, 0);
        bitmap.set(1, 1);
        bitmap.set(2, 1);
        bitmap.set(3, 2);
        bitmap.set(4, 4);

        let out = bitmap.shift_and(1, 1);
        assert_eq!(collect_bits(&out), vec![(0, 0), (2, 1)]);
    }

    #[test]
    fn boundary_shift_larger_than_dimensions_is_empty() {
        let mut bitmap = RectBitmap::new(5, 5);
        bitmap.set(2, 2);

        assert_eq!(bitmap.shift_and(5, 0).popcount(), 0);
        assert_eq!(bitmap.shift_and(-5, 0).popcount(), 0);
        assert_eq!(bitmap.shift_and(0, 5).popcount(), 0);
        assert_eq!(bitmap.shift_and(0, -5).popcount(), 0);
        assert_eq!(bitmap.shift_and(123, -123).popcount(), 0);
    }

    #[test]
    fn iter_set_bits_returns_expected_pairs() {
        let mut bitmap = RectBitmap::new(130, 3);
        bitmap.set(5, 0);
        bitmap.set(1, 0);
        bitmap.set(0, 1);
        bitmap.set(64, 2);
        bitmap.set(129, 2);

        assert_eq!(
            collect_bits(&bitmap),
            vec![(1, 0), (5, 0), (0, 1), (64, 2), (129, 2)]
        );
    }

    #[test]
    fn popcount_matches_expected_count() {
        let mut bitmap = RectBitmap::new(16, 2);
        bitmap.set(0, 0);
        bitmap.set(1, 0);
        bitmap.set(2, 0);
        bitmap.set(3, 1);
        bitmap.set(15, 1);

        assert_eq!(bitmap.popcount(), 5);
    }

    #[test]
    fn and_with_and_or_with_work() {
        let mut a = RectBitmap::new(8, 2);
        a.set(1, 0);
        a.set(2, 0);
        a.set(3, 1);

        let mut b = RectBitmap::new(8, 2);
        b.set(2, 0);
        b.set(4, 1);

        let mut anded = a.clone();
        anded.and_with(&b);
        assert_eq!(collect_bits(&anded), vec![(2, 0)]);

        let mut ored = a.clone();
        ored.or_with(&b);
        assert_eq!(collect_bits(&ored), vec![(1, 0), (2, 0), (3, 1), (4, 1)]);
    }

    #[test]
    fn width_100_padding_correctness() {
        let mut bitmap = RectBitmap::new(100, 2);
        bitmap.set(98, 0);
        bitmap.set(99, 0);
        bitmap.set(99, 1);

        bitmap.data[1] |= 1u64 << 40;
        bitmap.data[3] |= 1u64 << 50;

        assert_eq!(bitmap.popcount(), 3);
        assert_eq!(collect_bits(&bitmap), vec![(98, 0), (99, 0), (99, 1)]);

        let out = bitmap.shift_and(0, 1);
        assert_eq!(collect_bits(&out), vec![(99, 0)]);
        assert_eq!(out.popcount(), 1);

        assert_eq!(out.data[1] >> 36, 0);
        assert_eq!(out.data[3] >> 36, 0);
    }

    #[test]
    fn shift_across_word_boundaries_da_63() {
        let mut bitmap = RectBitmap::new(200, 1);
        bitmap.set(1, 0);
        bitmap.set(64, 0);

        let out = bitmap.shift_and(63, 0);
        assert_eq!(collect_bits(&out), vec![(1, 0)]);
    }

    #[test]
    fn shift_across_word_boundaries_da_64() {
        let mut bitmap = RectBitmap::new(200, 1);
        bitmap.set(2, 0);
        bitmap.set(66, 0);

        let out = bitmap.shift_and(64, 0);
        assert_eq!(collect_bits(&out), vec![(2, 0)]);
    }

    #[test]
    fn shift_across_word_boundaries_da_65() {
        let mut bitmap = RectBitmap::new(200, 1);
        bitmap.set(3, 0);
        bitmap.set(68, 0);

        let out = bitmap.shift_and(65, 0);
        assert_eq!(collect_bits(&out), vec![(3, 0)]);
    }
}
