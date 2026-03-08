use std::cmp::Ordering;
use std::ops::Add;

use super::gaussian_gen::cornacchia;
use super::rational_sieve::SegmentedSieve as RationalSegmentedSieve;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct GaussInt {
    pub a: i32,
    pub b: i32,
}

impl GaussInt {
    pub const fn new(a: i32, b: i32) -> Self {
        Self { a, b }
    }

    #[inline]
    pub fn norm(self) -> u64 {
        let a = self.a as i64;
        let b = self.b as i64;
        (a * a + b * b) as u64
    }

    #[inline]
    pub fn flip(self) -> Self {
        Self {
            a: self.b,
            b: self.a,
        }
    }
}

impl Add for GaussInt {
    type Output = Self;

    fn add(self, rhs: Self) -> Self::Output {
        Self {
            a: self.a + rhs.a,
            b: self.b + rhs.b,
        }
    }
}

fn gint_cmp(g1: &GaussInt, g2: &GaussInt) -> Ordering {
    let n1 = g1.norm();
    let n2 = g2.norm();
    if n1 == n2 {
        // C++ ordering: larger real part is considered smaller.
        g2.a.cmp(&g1.a)
    } else {
        n1.cmp(&n2)
    }
}

pub fn isqrt_u64(n: u64) -> u64 {
    if n <= 1 {
        return n;
    }

    let mut x = n;
    let mut y = x.div_ceil(2);
    while y < x {
        x = y;
        y = (x + n / x) / 2;
    }
    x
}

pub fn gaussian_sieving_primes(norm_bound: u64) -> Vec<GaussInt> {
    if norm_bound < 2 {
        return Vec::new();
    }

    let rational_sieve = RationalSegmentedSieve::new();
    let rational_primes = rational_sieve.sieve(norm_bound);

    let mut gaussian_primes = Vec::new();
    for p in rational_primes {
        if p == 2 {
            gaussian_primes.push(GaussInt::new(1, 1));
            continue;
        }

        if p % 4 == 1 {
            if p > norm_bound {
                break;
            }
            let (a, b) = cornacchia(p);
            let g = GaussInt::new(a as i32, b as i32);
            gaussian_primes.push(g);
            if g.b != 0 {
                gaussian_primes.push(g.flip());
            }
        } else if p % 4 == 3 && p.saturating_mul(p) <= norm_bound {
            gaussian_primes.push(GaussInt::new(p as i32, 0));
        }
    }

    gaussian_primes.sort_by(gint_cmp);
    gaussian_primes
}

pub struct BlockSieve {
    x: u32,
    y: u32,
    dx: u32,
    dy: u32,
    max_norm: u64,
    small_primes: Vec<GaussInt>,
    pub sieve_array: Vec<Vec<bool>>,
}

impl BlockSieve {
    pub fn new(x: u32, y: u32, dx: u32, dy: u32) -> Self {
        assert!(dx > 0, "dx must be positive");
        assert!(dy > 0, "dy must be positive");

        let x_upper = x as u64 + dx as u64 - 1;
        let y_upper = y as u64 + dy as u64 - 1;
        let max_norm = x_upper * x_upper + y_upper * y_upper;

        Self {
            x,
            y,
            dx,
            dy,
            max_norm,
            small_primes: Vec::new(),
            sieve_array: Vec::new(),
        }
    }

    pub fn max_norm(&self) -> u64 {
        self.max_norm
    }

    pub fn set_small_primes_from_reference(&mut self, primes: Vec<GaussInt>) {
        self.small_primes = primes;
    }

    pub fn set_sieve_array(&mut self) {
        self.sieve_array = vec![vec![true; self.dy as usize]; self.dx as usize];

        if self.x <= 1 && self.y == 0 {
            self.sieve_array[(1 - self.x) as usize][0] = false;
        }
        if self.y <= 1 && self.x == 0 {
            self.sieve_array[0][(1 - self.y) as usize] = false;
        }
    }

    pub fn sieve(&mut self) {
        for i in 0..self.small_primes.len() {
            let g = self.small_primes[i];
            self.cross_off_multiples(g);
        }
    }

    fn cross_off_multiples(&mut self, g: GaussInt) {
        let a = g.a as i64;
        let b = g.b as i64;
        let n = g.norm() as i64;
        let x = self.x as i64;
        let y = self.y as i64;
        let dx = self.dx as i64;
        let dy = self.dy as i64;

        let (mut c, c_upper) = if b != 0 {
            (
                (a * x + b * y + n - 1) / n,
                (a * (x + dx - 1) + b * (y + dy - 1)) / n,
            )
        } else {
            ((x + a - 1) / a, (x + dx - 1) / a)
        };

        while c <= c_upper {
            let (mut d, d_upper) = if b != 0 {
                let d1 = (a * c - x - dx + 1) as f64 / b as f64;
                let d2 = (y - b * c) as f64 / a as f64;
                let d_low = d1.max(d2).ceil() as i64;

                let d1 = (a * c - x) as f64 / b as f64;
                let d2 = (y + dy - 1 - b * c) as f64 / a as f64;
                let d_high = d1.min(d2).floor() as i64;
                (d_low, d_high)
            } else {
                ((y + a - 1) / a, (y + dy - 1) / a)
            };

            let mut u = a * c - b * d - x;
            let mut v = b * c + a * d - y;
            while d <= d_upper {
                self.sieve_array[u as usize][v as usize] = false;
                u -= b;
                v += a;
                d += 1;
            }
            c += 1;
        }

        if x <= a && a < x + dx && y <= b && b < y + dy {
            self.sieve_array[(a - x) as usize][(b - y) as usize] = true;
        }
        if x <= b && b < x + dx && y <= a && a < y + dy {
            self.sieve_array[(b - x) as usize][(a - y) as usize] = true;
        }
    }
}
