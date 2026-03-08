use std::time::{Duration, Instant};

use fxhash::FxHashMap;

use crate::block_sieve::BlockSieve;
use crate::offsets::compute_offsets;
use crate::sieve::PrimeStream;

pub struct StripRunner {
    jump_size: f64,
    block_size: u64,
    sieving_primes: Vec<(i32, i32)>,
    nearest_neighbors: Vec<(i32, i32)>,
    previous_dy: u32,
    left_boundary: Vec<Vec<(i32, i32)>>,
    component_sizes: Vec<u64>,
    verbose: bool,
}

pub struct StripResult {
    pub component_size: u64,
    pub farthest_x: u64,
    pub strips_processed: u64,
    pub elapsed: Duration,
}

impl StripRunner {
    pub fn new(step_size: f64, verbose: bool) -> Self {
        assert!(step_size >= 2.0, "jump size is too small for strip mode");

        let jump_size = step_size;
        let block_size = (jump_size * jump_size * 28_000_000.0) as u64;
        let nearest_neighbors = compute_offsets(jump_size).same_parity;

        let mut runner = Self {
            jump_size,
            block_size: block_size.max(1),
            sieving_primes: Vec::new(),
            nearest_neighbors,
            previous_dy: jump_size.floor() as u32,
            left_boundary: Vec::new(),
            component_sizes: Vec::new(),
            verbose,
        };
        runner.set_statics();
        runner
    }

    pub fn set_block_size(&mut self, block_size: u64) {
        assert!(block_size > 0, "block_size must be positive");
        self.block_size = block_size;
    }

    pub fn run(&mut self) -> StripResult {
        let start = Instant::now();

        let mut x = 0u32;
        let mut strips_processed = 0u64;
        let mut farthest_x = 0u64;

        loop {
            let (dx, dy) = self.compute_strip_geometry(x);
            strips_processed += 1;
            farthest_x = farthest_x.max(x as u64 + dx as u64 - 1);

            let propagated = self.process_strip(x, dx, dy);
            if self.verbose {
                eprintln!(
                    "strip={} x={} dx={} dy={} component0={} farthest_x={} elapsed={:?}",
                    strips_processed,
                    x,
                    dx,
                    dy,
                    self.component_sizes[0],
                    farthest_x,
                    start.elapsed()
                );
            }

            if !propagated {
                break;
            }

            let delta = Self::right_boundary_start(dx, self.jump_size) as u32;
            x += delta;
        }

        StripResult {
            component_size: self.component_sizes[0],
            farthest_x,
            strips_processed,
            elapsed: start.elapsed(),
        }
    }

    fn set_statics(&mut self) {
        // Count always includes 1+i even though parity offsets are centered at 2+i.
        let mut component = vec![(2, 1)];
        self.component_sizes = vec![2];

        // Matches SegmentedMoat::new initialization logic (lines 68-84).
        if self.jump_size - 1.0 > 3.0 {
            component.push((3, 0));
            component.push((3, 2));
            self.component_sizes[0] += 2;
        }
        if self.jump_size - 1.0 > 4.0 {
            component.push((4, 1));
            self.component_sizes[0] += 1;
        }
        if self.jump_size - 1.0 > 5.0 {
            component.push((5, 2));
            component.push((5, 4));
            self.component_sizes[0] += 2;
        }

        self.previous_dy = self.jump_size.floor() as u32;
        self.left_boundary = vec![component];
    }

    fn compute_strip_geometry(&self, x: u32) -> (u32, u32) {
        let x_f = x as f64;
        let dx = (self.block_size as f64 + (x_f * x_f) / 4.0).sqrt() - x_f / 2.0;
        let dx = dx.floor() as u32;
        let dy = x + dx;
        (dx, dy)
    }

    fn process_strip(&mut self, x: u32, dx: u32, dy: u32) -> bool {
        assert!(
            2.0 * self.jump_size <= dx as f64,
            "block size is not large enough to fit both boundaries"
        );

        let mut block = BlockSieve::new(x, 0, dx, dy);
        self.ensure_sieving_primes(block.max_norm());
        block.sieve(&self.sieving_primes);

        let mut left_component_lookup = FxHashMap::default();
        for (index, component) in self.left_boundary.iter().enumerate() {
            for &(a, b) in component {
                left_component_lookup.insert((a, b), index as u32);
            }
        }

        let left_boundary = &self.left_boundary;
        let mut right_boundary = vec![Vec::new(); left_boundary.len()];
        while right_boundary.len() < self.component_sizes.len() {
            right_boundary.push(Vec::new());
        }
        let mut has_component_propagated = vec![false; self.component_sizes.len()];
        let mut left_width = (self.jump_size - 1.0).ceil() as i32;
        for component in left_boundary {
            for &(a, _) in component {
                left_width = left_width.max(a + 1);
            }
        }
        let right_start = Self::right_boundary_start(dx, self.jump_size);

        Self::explore_left_boundary(
            left_width,
            right_start,
            x,
            dx,
            dy,
            &self.nearest_neighbors,
            left_boundary,
            &mut self.component_sizes,
            &mut right_boundary,
            &mut has_component_propagated,
            &mut left_component_lookup,
            &mut block.sieve_array,
        );

        let has_main_component_propagated = has_component_propagated[0];
        if has_main_component_propagated {
            Self::explore_right_boundary(
                left_width,
                right_start,
                x,
                dx,
                dy,
                &self.nearest_neighbors,
                left_boundary,
                &mut self.component_sizes,
                &mut right_boundary,
                &mut has_component_propagated,
                &mut left_component_lookup,
                &mut block.sieve_array,
            );

            let shift = Self::right_boundary_start(dx, self.jump_size);
            self.left_boundary = right_boundary;
            for component in &mut self.left_boundary {
                for g in component {
                    g.0 -= shift;
                }
            }
            self.previous_dy = dy;
        }

        has_main_component_propagated
    }

    fn explore_left_boundary(
        left_width: i32,
        right_start: i32,
        x: u32,
        dx: u32,
        dy: u32,
        nearest_neighbors: &[(i32, i32)],
        left_boundary: &[Vec<(i32, i32)>],
        component_sizes: &mut Vec<u64>,
        right_boundary: &mut Vec<Vec<(i32, i32)>>,
        has_component_propagated: &mut [bool],
        left_component_lookup: &mut FxHashMap<(i32, i32), u32>,
        sieve_array: &mut [Vec<bool>],
    ) {
        for index in 0..left_boundary.len() {
            if component_sizes[index] != 0 {
                Self::explore_component(
                    left_width,
                    right_start,
                    x,
                    dx,
                    dy,
                    nearest_neighbors,
                    left_boundary,
                    component_sizes,
                    right_boundary,
                    has_component_propagated,
                    left_component_lookup,
                    sieve_array,
                    index,
                    true,
                );
            }
        }

        for index in 1..component_sizes.len() {
            if !has_component_propagated[index] {
                component_sizes[index] = 0;
            }
        }
    }

    fn explore_right_boundary(
        left_width: i32,
        right_start: i32,
        x: u32,
        dx: u32,
        dy: u32,
        nearest_neighbors: &[(i32, i32)],
        left_boundary: &[Vec<(i32, i32)>],
        component_sizes: &mut Vec<u64>,
        right_boundary: &mut Vec<Vec<(i32, i32)>>,
        has_component_propagated: &mut Vec<bool>,
        left_component_lookup: &mut FxHashMap<(i32, i32), u32>,
        sieve_array: &mut [Vec<bool>],
    ) {
        let dx_i32 = dx as i32;
        let dy_i32 = dy as i32;
        let x_i32 = x as i32;

        for a in right_start..dx_i32 {
            for b in 0..dy_i32 {
                if sieve_array[a as usize][b as usize] && b < a + x_i32 {
                    let mut index = 1usize;
                    while index < component_sizes.len() {
                        if component_sizes[index] == 0 {
                            break;
                        }
                        index += 1;
                    }

                    if index == component_sizes.len() {
                        component_sizes.push(0);
                        has_component_propagated.push(true);
                        right_boundary.push(Vec::new());
                    }

                    right_boundary[index].push((a, b));
                    Self::explore_component(
                        left_width,
                        right_start,
                        x,
                        dx,
                        dy,
                        nearest_neighbors,
                        left_boundary,
                        component_sizes,
                        right_boundary,
                        has_component_propagated,
                        left_component_lookup,
                        sieve_array,
                        index,
                        false,
                    );
                }
            }
        }
    }

    #[allow(clippy::too_many_arguments)]
    fn explore_component(
        left_width: i32,
        right_start: i32,
        x: u32,
        dx: u32,
        dy: u32,
        nearest_neighbors: &[(i32, i32)],
        left_boundary: &[Vec<(i32, i32)>],
        component_sizes: &mut Vec<u64>,
        right_boundary: &mut Vec<Vec<(i32, i32)>>,
        has_component_propagated: &mut [bool],
        left_component_lookup: &mut FxHashMap<(i32, i32), u32>,
        sieve_array: &mut [Vec<bool>],
        starting_index: usize,
        starting_from_left: bool,
    ) {
        let mut count = 0u64;
        let mut stack = if starting_from_left {
            left_boundary[starting_index].clone()
        } else {
            std::mem::take(&mut right_boundary[starting_index])
        };

        let dx_i32 = dx as i32;
        let dy_i32 = dy as i32;
        for &(a, b) in &stack {
            if (0..dx_i32).contains(&a) && (0..dy_i32).contains(&b) {
                sieve_array[a as usize][b as usize] = false;
            }
        }

        let x_i32 = x as i32;
        while let Some((pa, pb)) = stack.pop() {
            if pa < left_width {
                if let Some(&index_raw) = left_component_lookup.get(&(pa, pb)) {
                    let index = index_raw as usize;
                    if index != starting_index {
                        count += component_sizes[index];
                        component_sizes[index] = 0;

                        for &(ga, gb) in &left_boundary[index] {
                            left_component_lookup.insert((ga, gb), starting_index as u32);
                            stack.push((ga, gb));
                            if (0..dx_i32).contains(&ga) && (0..dy_i32).contains(&gb) {
                                sieve_array[ga as usize][gb as usize] = false;
                            }
                        }
                    }
                }
            } else {
                count += 1;
                if pa >= right_start {
                    has_component_propagated[starting_index] = true;
                    right_boundary[starting_index].push((pa, pb));
                }
            }

            for &(du, dv) in nearest_neighbors {
                let ha = pa + du;
                let hb = pb + dv;
                if ha >= 0
                    && ha < dx_i32
                    && hb >= 0
                    && hb < dy_i32
                    && hb <= x_i32 + ha
                    && sieve_array[ha as usize][hb as usize]
                {
                    stack.push((ha, hb));
                    sieve_array[ha as usize][hb as usize] = false;
                }
            }
        }

        component_sizes[starting_index] += count;
    }

    fn ensure_sieving_primes(&mut self, max_norm: u64) {
        let target = isqrt_u64(max_norm);
        let current = self
            .sieving_primes
            .last()
            .copied()
            .map(norm_u64)
            .unwrap_or_default();
        if current >= target {
            return;
        }

        self.sieving_primes.clear();
        for g in PrimeStream::new(target) {
            self.sieving_primes.push((g.a, g.b));
            if g.b != 0 && g.a != g.b {
                self.sieving_primes.push((g.b, g.a));
            }
        }

        self.sieving_primes
            .sort_unstable_by_key(|&(a, b)| (norm_u64((a, b)), a, b));
    }

    #[inline]
    fn right_boundary_start(dx: u32, jump_size: f64) -> i32 {
        (dx as f64 - jump_size + 1.0).floor() as i32
    }
}

#[inline]
fn norm_u64(g: (i32, i32)) -> u64 {
    let a = g.0 as i64;
    let b = g.1 as i64;
    (a * a + b * b) as u64
}

#[inline]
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

#[cfg(test)]
mod tests {
    use super::StripRunner;

    #[test]
    fn k_squared_4_component_size_matches_reference() {
        let mut runner = StripRunner::new((4.0f64).sqrt() + 0.001, false);
        runner.set_block_size(1_000_000);
        let result = runner.run();
        assert_eq!(result.component_size, 92);
    }

    #[test]
    fn k_squared_9_component_size_matches_reference() {
        let mut runner = StripRunner::new((9.0f64).sqrt() + 0.001, false);
        runner.set_block_size(1_000_000);
        let result = runner.run();
        assert_eq!(result.component_size, 380);
    }
}
