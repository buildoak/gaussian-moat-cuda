#[derive(Debug, Clone)]
pub struct BlockSieve {
    pub x: u32,
    pub y: u32,
    pub dx: u32,
    pub dy: u32,
    pub sieve_array: Vec<Vec<bool>>,
}

impl BlockSieve {
    pub fn new(x: u32, y: u32, dx: u32, dy: u32) -> Self {
        assert!(dx > 0, "dx must be positive");
        assert!(dy > 0, "dy must be positive");

        let mut sieve_array = vec![vec![true; dy as usize]; dx as usize];

        // Cross off 1 and i when those points are inside the block.
        if (x..x + dx).contains(&1) && y == 0 {
            sieve_array[(1 - x) as usize][0] = false;
        }
        if x == 0 && (y..y + dy).contains(&1) {
            sieve_array[0][(1 - y) as usize] = false;
        }

        Self {
            x,
            y,
            dx,
            dy,
            sieve_array,
        }
    }

    #[inline]
    pub fn max_norm(&self) -> u64 {
        let x_hi = self.x as u64 + self.dx as u64 - 1;
        let y_hi = self.y as u64 + self.dy as u64 - 1;
        x_hi * x_hi + y_hi * y_hi
    }

    pub fn sieve(&mut self, sieving_primes: &[(i32, i32)]) {
        let max_norm = self.max_norm();
        for &g in sieving_primes {
            if norm_u64(g) <= max_norm {
                self.cross_off(g);
            }
        }
    }

    fn cross_off(&mut self, g: (i32, i32)) {
        let a = g.0 as i64;
        let b = g.1 as i64;
        if a <= 0 {
            return;
        }

        let norm_g = a * a + b * b;
        let x = self.x as i64;
        let y = self.y as i64;
        let dx = self.dx as i64;
        let dy = self.dy as i64;
        let x_hi = x + dx - 1;
        let y_hi = y + dy - 1;

        let (c_min, c_max) = if b == 0 {
            (ceil_div(x, a), floor_div(x_hi, a))
        } else {
            (
                ceil_div(a * x + b * y, norm_g),
                floor_div(a * x_hi + b * y_hi, norm_g),
            )
        };

        for c in c_min..=c_max {
            let (d_min, d_max) = if b == 0 {
                (ceil_div(y, a), floor_div(y_hi, a))
            } else {
                // real = ac - bd, imag = bc + ad
                // d lower bound from: real < x + dx and imag >= y
                let d_lo_real = ceil_div(a * c - x - dx + 1, b);
                let d_lo_imag = ceil_div(y - b * c, a);
                let d_min = d_lo_real.max(d_lo_imag);

                // d upper bound from: real >= x and imag < y + dy
                let d_hi_real = floor_div(a * c - x, b);
                let d_hi_imag = floor_div(y_hi - b * c, a);
                let d_max = d_hi_real.min(d_hi_imag);

                (d_min, d_max)
            };

            if d_min > d_max {
                continue;
            }

            let mut u_local = a * c - b * d_min - x;
            let mut v_local = b * c + a * d_min - y;

            for _ in d_min..=d_max {
                if (0..dx).contains(&u_local) && (0..dy).contains(&v_local) {
                    self.sieve_array[u_local as usize][v_local as usize] = false;
                }
                u_local -= b;
                v_local += a;
            }
        }

        self.restore_prime(a, b);
        self.restore_prime(b, a);
    }

    fn restore_prime(&mut self, a: i64, b: i64) {
        let x = self.x as i64;
        let y = self.y as i64;
        let dx = self.dx as i64;
        let dy = self.dy as i64;
        if a >= x && a < x + dx && b >= y && b < y + dy {
            self.sieve_array[(a - x) as usize][(b - y) as usize] = true;
        }
    }
}

#[inline]
fn norm_u64(g: (i32, i32)) -> u64 {
    let a = g.0 as i64;
    let b = g.1 as i64;
    (a * a + b * b) as u64
}

#[inline]
fn floor_div(n: i64, d: i64) -> i64 {
    assert!(d != 0, "division by zero");
    let q = n / d;
    let r = n % d;
    if r != 0 && ((r > 0) != (d > 0)) {
        q - 1
    } else {
        q
    }
}

#[inline]
fn ceil_div(n: i64, d: i64) -> i64 {
    assert!(d != 0, "division by zero");
    let q = n / d;
    let r = n % d;
    if r != 0 && ((r > 0) == (d > 0)) {
        q + 1
    } else {
        q
    }
}

#[cfg(test)]
mod tests {
    use super::{norm_u64, BlockSieve};
    use crate::sieve::PrimeStream;

    fn is_prime_u64(n: u64) -> bool {
        if n < 2 {
            return false;
        }
        if n == 2 {
            return true;
        }
        if n.is_multiple_of(2) {
            return false;
        }

        let mut d = 3u64;
        while (d as u128) * (d as u128) <= n as u128 {
            if n.is_multiple_of(d) {
                return false;
            }
            d += 2;
        }
        true
    }

    fn is_gaussian_prime(a: i32, b: i32) -> bool {
        if a == 0 && b == 0 {
            return false;
        }

        let abs_a = a.unsigned_abs() as u64;
        let abs_b = b.unsigned_abs() as u64;
        if abs_a == 0 || abs_b == 0 {
            let p = abs_a.max(abs_b);
            return p % 4 == 3 && is_prime_u64(p);
        }

        is_prime_u64(abs_a * abs_a + abs_b * abs_b)
    }

    fn isqrt_u64(n: u64) -> u64 {
        let mut x = (n as f64).sqrt() as u64;
        while (x as u128 + 1) * (x as u128 + 1) <= n as u128 {
            x += 1;
        }
        while (x as u128) * (x as u128) > n as u128 {
            x -= 1;
        }
        x
    }

    fn collect_sieving_primes(max_norm: u64) -> Vec<(i32, i32)> {
        let bound = isqrt_u64(max_norm);
        let mut primes = Vec::new();

        for g in PrimeStream::new(bound) {
            primes.push((g.a, g.b));
            if g.b != 0 && g.a != g.b {
                primes.push((g.b, g.a));
            }
        }

        primes.sort_unstable_by_key(|&g| (norm_u64(g), g.0, g.1));
        primes
    }

    #[test]
    fn origin_block_contains_known_gaussian_primes() {
        let mut sieve = BlockSieve::new(0, 0, 8, 8);
        let primes = collect_sieving_primes(sieve.max_norm());
        sieve.sieve(&primes);

        assert!(sieve.sieve_array[1][1]); // 1+i
        assert!(sieve.sieve_array[2][1]); // 2+i
        assert!(sieve.sieve_array[1][2]); // 1+2i
        assert!(sieve.sieve_array[3][0]); // 3
        assert!(sieve.sieve_array[3][2]); // 3+2i
        assert!(!sieve.sieve_array[1][0]); // 1
        assert!(!sieve.sieve_array[0][1]); // i
        assert!(!sieve.sieve_array[2][0]); // 2
        assert!(!sieve.sieve_array[2][2]); // 2+2i
    }

    #[test]
    fn shifted_block_matches_bruteforce_count() {
        let (x, y, dx, dy) = (17u32, 11u32, 20u32, 15u32);
        let mut sieve = BlockSieve::new(x, y, dx, dy);
        let primes = collect_sieving_primes(sieve.max_norm());
        sieve.sieve(&primes);

        let mut sieve_count = 0usize;
        let mut brute_count = 0usize;

        for a in 0..dx as i32 {
            for b in 0..dy as i32 {
                if sieve.sieve_array[a as usize][b as usize] {
                    sieve_count += 1;
                }
                let global_a = x as i32 + a;
                let global_b = y as i32 + b;
                if is_gaussian_prime(global_a, global_b) {
                    brute_count += 1;
                }
            }
        }

        assert_eq!(sieve_count, brute_count);
    }
}
