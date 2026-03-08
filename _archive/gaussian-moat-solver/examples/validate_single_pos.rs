/// Validation: Compare single-position checking vs 8-position checking
/// at small scale to verify the single-position correctness argument.
use gaussian_moat_solver::sieve::prime_stream::SegmentedPrimeStream;
use gaussian_moat_solver::math::offsets;
use std::collections::HashMap;

fn main() {
    for k_squared in [20u64, 26, 36] {
        let norm_bound = 100_000u64;
        let full_offsets = offsets::get_offsets(k_squared).to_vec();

        let mut stream = SegmentedPrimeStream::new(norm_bound, k_squared);

        // Collect all primes
        let mut primes = Vec::new();
        while let Some(p) = stream.next() {
            primes.push((p.a, p.b, p.norm));
        }

        // Build spatial index with all 8 associates
        let mut band: HashMap<(i32, i32), usize> = HashMap::new();
        for (idx, &(a, b, _norm)) in primes.iter().enumerate() {
            let associates = [
                (a, b), (-a, b), (a, -b), (-a, -b),
                (b, a), (-b, a), (b, -a), (-b, -a),
            ];
            for pos in associates {
                band.entry(pos).or_insert(idx);
            }
        }

        // Method 1: Single-position checking (from (a, b) only)
        let mut edges_single: Vec<(usize, usize)> = Vec::new();
        for (idx, &(a, b, _norm)) in primes.iter().enumerate() {
            for &(da, db) in &full_offsets {
                let na = a + da;
                let nb = b + db;
                if let Some(&neighbor_idx) = band.get(&(na, nb)) {
                    if neighbor_idx != idx {
                        let (lo, hi) = if idx < neighbor_idx { (idx, neighbor_idx) } else { (neighbor_idx, idx) };
                        edges_single.push((lo, hi));
                    }
                }
            }
        }
        edges_single.sort_unstable();
        edges_single.dedup();

        // Method 2: 8-position checking (from all associates)
        let mut edges_full: Vec<(usize, usize)> = Vec::new();
        for (idx, &(a, b, _norm)) in primes.iter().enumerate() {
            let associates = [
                (a, b), (-a, b), (a, -b), (-a, -b),
                (b, a), (-b, a), (b, -a), (-b, -a),
            ];
            for &(pa, pb) in &associates {
                for &(da, db) in &full_offsets {
                    let na = pa + da;
                    let nb = pb + db;
                    if let Some(&neighbor_idx) = band.get(&(na, nb)) {
                        if neighbor_idx != idx {
                            let (lo, hi) = if idx < neighbor_idx { (idx, neighbor_idx) } else { (neighbor_idx, idx) };
                            edges_full.push((lo, hi));
                        }
                    }
                }
            }
        }
        edges_full.sort_unstable();
        edges_full.dedup();

        // Compare
        let missing = edges_full.iter().filter(|e| !edges_single.contains(e)).count();
        let extra = edges_single.iter().filter(|e| !edges_full.contains(e)).count();

        println!("k^2={}: primes={}, edges_single={}, edges_full={}, missing={}, extra={}",
            k_squared, primes.len(), edges_single.len(), edges_full.len(), missing, extra);

        if missing > 0 {
            println!("  WARNING: Single-position checking MISSES {} edges!", missing);
            // Show first few missing edges
            for e in edges_full.iter().filter(|e| !edges_single.contains(e)).take(5) {
                let (a1, b1, _) = primes[e.0];
                let (a2, b2, _) = primes[e.1];
                println!("  Missing edge: prime[{}]=({},{}) -- prime[{}]=({},{})",
                    e.0, a1, b1, e.1, a2, b2);
            }
        }
        if extra > 0 {
            println!("  WARNING: Single-position checking has {} EXTRA edges!", extra);
        }
        if missing == 0 && extra == 0 {
            println!("  PASS: Single-position checking is correct!");
        }
    }
}
