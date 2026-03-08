use std::time::{Duration, Instant};

use crate::compute::block_sieve::{gaussian_sieving_primes, isqrt_u64, BlockSieve, GaussInt};

pub struct SegmentedMoatResult {
    pub trapped: bool,
    pub component_size: u64,
    pub farthest_real_part: u64,
    pub strips_processed: u64,
    pub time_elapsed: Duration,
}

pub struct SegmentedMoat {
    jump_size: f64,
    block_size: u64,
    sieving_primes_norm_bound: u64,
    sieving_primes: Vec<GaussInt>,
    nearest_neighbors: Vec<GaussInt>,
    previous_dy: u32,
    left_boundary: Vec<Vec<(i32, i32)>>,
    component_sizes: Vec<u64>,
    verbose: bool,
}

impl SegmentedMoat {
    pub fn new(step_size: f64, verbose: bool) -> Self {
        let tolerance = 1e-3;
        let jump_size = step_size + tolerance;

        assert!(
            jump_size >= 2.0,
            "jump size is too small for this implementation"
        );
        assert!(
            jump_size < 6.0,
            "jump size is too large for this implementation"
        );

        let block_size = if jump_size < 4.0 {
            1_000_000
        } else if jump_size < 4.1 {
            10_000_000
        } else if jump_size < 4.45 {
            50_000_000
        } else {
            1_000_000_000
        };

        let sieving_primes_norm_bound = 10_000;
        let sieving_primes = gaussian_sieving_primes(sieving_primes_norm_bound);

        let mut nearest_neighbors = Vec::new();
        let start = -(jump_size.floor() as i32);
        let end = jump_size.ceil() as i32;
        for u in start..end {
            for v in start..end {
                if (u != 0 || v != 0)
                    && ((u as i64 * u as i64 + v as i64 * v as i64) as f64 <= jump_size * jump_size)
                    && (u.abs() % 2 == v.abs() % 2)
                {
                    nearest_neighbors.push(GaussInt::new(u, v));
                }
            }
        }

        let previous_dy = jump_size.floor() as u32;

        let mut component = vec![(2, 1)];
        let mut component_sizes = vec![2]; // 1+i and 2+i

        if jump_size - 1.0 > 3.0 {
            component.push((3, 0));
            component.push((3, 2));
            component_sizes[0] += 2;
        }
        if jump_size - 1.0 > 4.0 {
            component.push((4, 1));
            component_sizes[0] += 1;
        }
        if jump_size - 1.0 > 5.0 {
            component.push((5, 2));
            component.push((5, 4));
            component_sizes[0] += 2;
        }

        Self {
            jump_size,
            block_size,
            sieving_primes_norm_bound,
            sieving_primes,
            nearest_neighbors,
            previous_dy,
            left_boundary: vec![component],
            component_sizes,
            verbose,
        }
    }

    pub fn set_block_size(&mut self, block_size: u64) {
        assert!(block_size > 0, "block_size must be > 0");
        self.block_size = block_size;
    }

    pub fn run(&mut self) -> SegmentedMoatResult {
        let start = Instant::now();

        let mut x = 0u32;
        let mut strips_processed = 0u64;
        let mut farthest_real_part = 0u64;

        loop {
            let x_f = x as f64;
            let dx = (self.block_size as f64 + x_f * x_f / 4.0).sqrt() - x_f / 2.0;
            let dx = dx.floor() as u32;
            let dy = x + dx;

            strips_processed += 1;
            farthest_real_part = farthest_real_part.max(x as u64 + dx as u64 - 1);

            let propagated = self.process_strip(x, dx, dy);
            if self.verbose {
                eprintln!(
                    "strip={} x={} dx={} dy={} component0={} farthest_real_part={} elapsed={:?}",
                    strips_processed,
                    x,
                    dx,
                    dy,
                    self.component_sizes[0],
                    farthest_real_part,
                    start.elapsed()
                );
            }

            if !propagated {
                break;
            }

            let delta = Self::right_boundary_start(dx, self.jump_size) as u32;
            x += delta;
        }

        SegmentedMoatResult {
            trapped: true,
            component_size: self.component_sizes[0],
            farthest_real_part,
            strips_processed,
            time_elapsed: start.elapsed(),
        }
    }

    fn left_boundary_width(jump_size: f64) -> i32 {
        (jump_size - 1.0).ceil() as i32
    }

    fn right_boundary_start(dx: u32, jump_size: f64) -> i32 {
        ((dx as f64) - jump_size + 1.0).floor() as i32
    }

    fn ensure_sieving_primes(&mut self, max_norm: u64) {
        if self.sieving_primes.is_empty() {
            self.sieving_primes = gaussian_sieving_primes(self.sieving_primes_norm_bound);
        }

        let target = isqrt_u64(max_norm);
        while self
            .sieving_primes
            .last()
            .map(|g| g.norm())
            .unwrap_or_default()
            < target
        {
            self.sieving_primes_norm_bound *= 2;
            self.sieving_primes = gaussian_sieving_primes(self.sieving_primes_norm_bound);
        }
    }

    fn explore_component(
        jump_size: f64,
        left_width: i32,
        x: u32,
        dx: u32,
        dy: u32,
        nearest_neighbors: &[GaussInt],
        left_boundary: &[Vec<(i32, i32)>],
        component_sizes: &mut Vec<u64>,
        right_boundary: &mut Vec<Vec<(i32, i32)>>,
        has_component_propagated: &mut Vec<bool>,
        left_component_lookup: &mut [Vec<u32>],
        sieve_array: &mut [Vec<bool>],
        starting_index: usize,
        starting_from_left: bool,
    ) {
        let mut count = 0u64;
        let mut to_explore = if starting_from_left {
            left_boundary[starting_index].clone()
        } else {
            std::mem::take(&mut right_boundary[starting_index])
        };

        for &(a, b) in &to_explore {
            sieve_array[a as usize][b as usize] = false;
        }

        let right_start = Self::right_boundary_start(dx, jump_size);
        let x_i32 = x as i32;
        let dx_i32 = dx as i32;
        let dy_i32 = dy as i32;

        while let Some((pa, pb)) = to_explore.pop() {
            if pa < left_width {
                let index = left_component_lookup[pa as usize][pb as usize] as usize;
                if index != starting_index {
                    count += component_sizes[index];
                    component_sizes[index] = 0;

                    for &(ga, gb) in &left_boundary[index] {
                        left_component_lookup[ga as usize][gb as usize] = starting_index as u32;
                        to_explore.push((ga, gb));
                        sieve_array[ga as usize][gb as usize] = false;
                    }
                }
            } else {
                count += 1;
                if pa >= right_start {
                    has_component_propagated[starting_index] = true;
                    right_boundary[starting_index].push((pa, pb));
                }
            }

            for q in nearest_neighbors {
                let ha = pa + q.a;
                let hb = pb + q.b;
                if ha >= 0
                    && ha < dx_i32
                    && hb >= 0
                    && hb < dy_i32
                    && hb <= x_i32 + ha
                    && sieve_array[ha as usize][hb as usize]
                {
                    to_explore.push((ha, hb));
                    sieve_array[ha as usize][hb as usize] = false;
                }
            }
        }

        component_sizes[starting_index] += count;
    }

    fn explore_left_boundary(
        jump_size: f64,
        left_width: i32,
        x: u32,
        dx: u32,
        dy: u32,
        nearest_neighbors: &[GaussInt],
        left_boundary: &[Vec<(i32, i32)>],
        component_sizes: &mut Vec<u64>,
        right_boundary: &mut Vec<Vec<(i32, i32)>>,
        has_component_propagated: &mut Vec<bool>,
        left_component_lookup: &mut [Vec<u32>],
        sieve_array: &mut [Vec<bool>],
    ) {
        for index in 0..left_boundary.len() {
            if component_sizes[index] != 0 {
                Self::explore_component(
                    jump_size,
                    left_width,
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
        jump_size: f64,
        left_width: i32,
        x: u32,
        dx: u32,
        dy: u32,
        nearest_neighbors: &[GaussInt],
        left_boundary: &[Vec<(i32, i32)>],
        component_sizes: &mut Vec<u64>,
        right_boundary: &mut Vec<Vec<(i32, i32)>>,
        has_component_propagated: &mut Vec<bool>,
        left_component_lookup: &mut [Vec<u32>],
        sieve_array: &mut [Vec<bool>],
    ) {
        let start_a = Self::right_boundary_start(dx, jump_size);
        let dx_i32 = dx as i32;
        let dy_i32 = dy as i32;
        let x_i32 = x as i32;

        for a in start_a..dx_i32 {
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
                        jump_size,
                        left_width,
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

    fn process_strip(&mut self, x: u32, dx: u32, dy: u32) -> bool {
        let mut block = BlockSieve::new(x, 0, dx, dy);

        assert!(
            2.0 * self.jump_size <= dx as f64,
            "block size is not large enough to fit both boundaries within sieve_array"
        );

        let mut lookup_width = Self::left_boundary_width(self.jump_size) as usize;
        for component in &self.left_boundary {
            for &(a, _) in component {
                lookup_width = lookup_width.max(a as usize + 1);
            }
        }
        let left_width = lookup_width as i32;
        let mut left_component_lookup = vec![vec![0u32; self.previous_dy as usize]; lookup_width];

        for (index, component) in self.left_boundary.iter().enumerate() {
            for &(a, b) in component {
                left_component_lookup[a as usize][b as usize] = index as u32;
            }
        }

        self.ensure_sieving_primes(block.max_norm());
        let mut small_primes = Vec::new();
        for g in &self.sieving_primes {
            if g.norm() <= block.max_norm() {
                small_primes.push(*g);
            } else {
                break;
            }
        }
        block.set_small_primes_from_reference(small_primes);
        block.set_sieve_array();
        block.sieve();

        let left_boundary = &self.left_boundary;
        let mut right_boundary = vec![Vec::new(); left_boundary.len()];
        while right_boundary.len() < self.component_sizes.len() {
            right_boundary.push(Vec::new());
        }
        let mut has_component_propagated = vec![false; self.component_sizes.len()];

        Self::explore_left_boundary(
            self.jump_size,
            left_width,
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
                self.jump_size,
                left_width,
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
                for gint in component {
                    gint.0 -= shift;
                }
            }
            self.previous_dy = dy;
        }

        has_main_component_propagated
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_segmented_moat_k2() {
        let mut sm = SegmentedMoat::new(2.0, false);
        let result = sm.run();
        assert!(result.trapped);
        assert_eq!(
            result.component_size, 92,
            "k=2 octant component should be 92"
        );
    }

    #[test]
    fn test_segmented_moat_k3() {
        let mut sm = SegmentedMoat::new(3.0, false);
        let result = sm.run();
        assert!(result.trapped);
        assert_eq!(
            result.component_size, 380,
            "k=3 octant component should be 380"
        );
    }

    #[test]
    fn test_segmented_moat_k3_5() {
        let mut sm = SegmentedMoat::new(3.5, false);
        let result = sm.run();
        assert!(result.trapped);
        assert_eq!(
            result.component_size, 31_221,
            "k=3.5 octant component should be 31221"
        );
    }

    #[test]
    fn test_segmented_moat_k4() {
        let mut sm = SegmentedMoat::new(4.0, false);
        let result = sm.run();
        assert!(result.trapped);
        assert_eq!(
            result.component_size, 347_638,
            "k=4 octant component should be 347638"
        );
    }

    #[test]
    fn test_segmented_moat_k4_3() {
        let mut sm = SegmentedMoat::new(4.3, false);
        let result = sm.run();
        assert!(result.trapped);
        assert_eq!(
            result.component_size, 2_386_129,
            "k=4.3 component should be 2386129"
        );
    }
}
