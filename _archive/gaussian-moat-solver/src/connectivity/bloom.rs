use rustc_hash::FxHasher;
use std::hash::Hasher;

pub struct BloomFilter {
    // Bit array stored as u64 words.
    bits: Vec<u64>,
    // Total number of bits.
    num_bits: usize,
    // Number of hash functions.
    num_hashes: u8,
}

impl BloomFilter {
    /// Create with given expected items and false positive rate.
    /// Formula: m = -n*ln(p) / (ln2)^2, k = (m/n)*ln2.
    pub fn new(expected_items: usize, fpr: f64) -> Self {
        let expected_items = expected_items.max(1);
        let fpr = if fpr.is_finite() {
            fpr.clamp(f64::MIN_POSITIVE, 1.0 - f64::EPSILON)
        } else {
            0.05
        };

        let ln2 = std::f64::consts::LN_2;
        let num_bits = (-(expected_items as f64) * fpr.ln() / (ln2 * ln2)).ceil() as usize;
        let num_bits = num_bits.max(64);
        let num_hashes = ((num_bits as f64 / expected_items as f64) * ln2).ceil() as u8;
        let num_hashes = num_hashes.clamp(1, 8);
        let words = num_bits.div_ceil(64);

        Self {
            bits: vec![0u64; words],
            num_bits,
            num_hashes,
        }
    }

    /// Insert a Morton key into the Bloom filter.
    #[inline]
    pub fn insert(&mut self, key: u64) {
        // Kirsch-Mitzenmacher optimization: h_i(x) = h1(x) + i*h2(x).
        let (h1, h2) = self.hash_pair(key);
        for i in 0..self.num_hashes as u64 {
            let bit_idx = (h1.wrapping_add(i.wrapping_mul(h2))) % (self.num_bits as u64);
            let word = bit_idx / 64;
            let bit = bit_idx % 64;
            self.bits[word as usize] |= 1u64 << bit;
        }
    }

    /// Check if key might be present. No false negatives, possible false positives.
    #[inline]
    pub fn maybe_contains(&self, key: u64) -> bool {
        let (h1, h2) = self.hash_pair(key);
        for i in 0..self.num_hashes as u64 {
            let bit_idx = (h1.wrapping_add(i.wrapping_mul(h2))) % (self.num_bits as u64);
            let word = bit_idx / 64;
            let bit = bit_idx % 64;
            if self.bits[word as usize] & (1u64 << bit) == 0 {
                return false;
            }
        }
        true
    }

    /// Clear all bits.
    pub fn clear(&mut self) {
        self.bits.fill(0);
    }

    #[inline]
    fn hash_pair(&self, key: u64) -> (u64, u64) {
        let mut h = FxHasher::default();
        h.write_u64(key);
        let h1 = h.finish();

        let mut h = FxHasher::default();
        h.write_u64(key.wrapping_mul(0x517c_c1b7_2722_0a95));
        let h2 = h.finish();

        (h1, h2)
    }
}

#[cfg(test)]
mod tests {
    use super::BloomFilter;

    #[inline]
    fn sample_key(i: u64) -> u64 {
        // SplitMix64-style mixing for stable, well-distributed test keys.
        let mut x = i.wrapping_add(0x9e37_79b9_7f4a_7c15);
        x = (x ^ (x >> 30)).wrapping_mul(0xbf58_476d_1ce4_e5b9);
        x = (x ^ (x >> 27)).wrapping_mul(0x94d0_49bb_1331_11eb);
        x ^ (x >> 31)
    }

    #[test]
    fn inserted_items_are_always_found() {
        let mut bloom = BloomFilter::new(20_000, 0.05);
        for i in 0..20_000u64 {
            bloom.insert(sample_key(i));
        }

        for i in 0..20_000u64 {
            assert!(
                bloom.maybe_contains(sample_key(i)),
                "false negative at index {}",
                i
            );
        }
    }

    #[test]
    fn false_positive_rate_is_within_expected_bounds() {
        let mut bloom = BloomFilter::new(20_000, 0.05);
        for i in 0..20_000u64 {
            bloom.insert(sample_key(i));
        }

        let probes = 20_000u64;
        let mut false_positives = 0u64;
        for i in 20_000..(20_000 + probes) {
            if bloom.maybe_contains(sample_key(i)) {
                false_positives += 1;
            }
        }

        let fp_rate = false_positives as f64 / probes as f64;
        assert!(
            fp_rate <= 0.10,
            "false positive rate too high: {:.4}",
            fp_rate
        );
    }

    #[test]
    fn clear_removes_entries() {
        let mut bloom = BloomFilter::new(1_000, 0.05);
        for i in 0..1_000u64 {
            bloom.insert(sample_key(i));
        }
        bloom.clear();

        for i in 0..1_000u64 {
            assert!(
                !bloom.maybe_contains(sample_key(i)),
                "key {} should be absent after clear",
                i
            );
        }
    }
}
