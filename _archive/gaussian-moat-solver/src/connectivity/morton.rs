/// Interleave bits of two u32 values into a u64 Morton code.
/// Ensures points close in 2D get similar codes for cache-efficient binary search.
#[inline]
pub fn morton_encode(a: u32, b: u32) -> u64 {
    split_by_1(a) | (split_by_1(b) << 1)
}

/// Decode a u64 Morton code into two u32 coordinates.
#[inline]
pub fn morton_decode(code: u64) -> (u32, u32) {
    (compact_by_1(code), compact_by_1(code >> 1))
}

#[inline]
fn split_by_1(x: u32) -> u64 {
    let mut x = x as u64;
    x = (x | (x << 16)) & 0x0000_FFFF_0000_FFFF;
    x = (x | (x << 8)) & 0x00FF_00FF_00FF_00FF;
    x = (x | (x << 4)) & 0x0F0F_0F0F_0F0F_0F0F;
    x = (x | (x << 2)) & 0x3333_3333_3333_3333;
    x = (x | (x << 1)) & 0x5555_5555_5555_5555;
    x
}

#[inline]
fn compact_by_1(x: u64) -> u32 {
    let mut x = x & 0x5555_5555_5555_5555;
    x = (x | (x >> 1)) & 0x3333_3333_3333_3333;
    x = (x | (x >> 2)) & 0x0F0F_0F0F_0F0F_0F0F;
    x = (x | (x >> 4)) & 0x00FF_00FF_00FF_00FF;
    x = (x | (x >> 8)) & 0x0000_FFFF_0000_FFFF;
    x = (x | (x >> 16)) & 0x0000_0000_FFFF_FFFF;
    x as u32
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn roundtrip_small_values() {
        for a in 0..1024u32 {
            let b = (a * 37) % 1024;
            let code = morton_encode(a, b);
            let decoded = morton_decode(code);
            assert_eq!((a, b), decoded);
        }
    }

    #[test]
    fn roundtrip_large_values() {
        let samples = [
            (0u32, 0u32),
            (1, 1),
            (100, 50),
            (10_000, 5_000),
            (80_000_000, 40_000_000),
            (100_000_000, 99_999_999),
        ];

        for (a, b) in samples {
            let code = morton_encode(a, b);
            let decoded = morton_decode(code);
            assert_eq!((a, b), decoded);
        }
    }
}
