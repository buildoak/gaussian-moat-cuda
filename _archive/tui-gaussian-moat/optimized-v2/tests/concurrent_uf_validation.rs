use std::collections::HashMap;
use std::sync::Arc;
use std::thread;

use tui_gaussian_moat_optimized::compute::concurrent_uf::ConcurrentUnionFind;
use tui_gaussian_moat_optimized::compute::early_term_bfs::{EarlyTermBfs, EarlyTermBfsResult};
use tui_gaussian_moat_optimized::compute::rayon_bfs::{RayonBfs, RayonBfsResult};

fn run_seq_and_par(
    norm_bound: u64,
    strip_height: u64,
    step_size: f64,
    patience: u32,
) -> (EarlyTermBfsResult, RayonBfsResult) {
    let seq_start = std::time::Instant::now();
    let seq_result = EarlyTermBfs::new(norm_bound, strip_height, step_size, patience).run();
    let seq_time = seq_start.elapsed();

    let par_start = std::time::Instant::now();
    let par_result = RayonBfs::new(norm_bound, strip_height, step_size, patience).run();
    let par_time = par_start.elapsed();

    eprintln!(
        "Sequential: size={}, time={:.3}s",
        seq_result.origin_component_size,
        seq_time.as_secs_f64()
    );
    eprintln!(
        "Parallel:   size={}, time={:.3}s",
        par_result.origin_component_size,
        par_time.as_secs_f64()
    );

    (seq_result, par_result)
}

fn xorshift64(state: &mut u64) -> u64 {
    let mut x = *state;
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    *state = x;
    x
}

#[test]
fn test_concurrent_uf_basic() {
    let uf = ConcurrentUnionFind::new(1000);

    let mut ids = Vec::with_capacity(100);
    for i in 0..100u64 {
        ids.push(uf.add_with_norm(i + 1));
    }

    assert_eq!(uf.len(), 100);
    assert_eq!(uf.component_count(), 100);

    for i in 1..50 {
        assert!(uf.union(ids[i - 1], ids[i]));
    }
    for i in 51..100 {
        assert!(uf.union(ids[i - 1], ids[i]));
    }

    assert_eq!(uf.component_size(ids[0]), 50);
    assert_eq!(uf.component_size(ids[99]), 50);
    assert_eq!(uf.component_max_norm(ids[0]), 50);
    assert_eq!(uf.component_max_norm(ids[99]), 100);

    assert!(uf.union(ids[49], ids[50]));

    let root0 = uf.find(ids[0]);
    for &id in &ids {
        assert_eq!(uf.find(id), root0);
    }

    assert_eq!(uf.component_count(), 1);
    assert_eq!(uf.component_size(ids[0]), 100);
    assert_eq!(uf.component_max_norm(ids[0]), 100);
}

#[test]
fn test_concurrent_uf_stress() {
    let n = 10_000usize;
    let uf = Arc::new(ConcurrentUnionFind::new(n));

    for i in 0..n {
        uf.add_with_norm((i as u64) + 1);
    }
    assert_eq!(uf.len(), n);

    let mut handles = Vec::new();
    for t in 0..8u64 {
        let uf_cloned = Arc::clone(&uf);
        handles.push(thread::spawn(move || {
            let mut state =
                0x9E37_79B9_7F4A_7C15u64 ^ (t + 1).wrapping_mul(0xBF58_476D_1CE4_E5B9u64);
            let iterations = 50_000usize;
            for _ in 0..iterations {
                let a = (xorshift64(&mut state) as usize) % n;
                let b = (xorshift64(&mut state) as usize) % n;
                uf_cloned.union(a, b);
            }
        }));
    }

    for h in handles {
        h.join().expect("stress union thread panicked");
    }

    let mut counts: HashMap<usize, usize> = HashMap::new();
    for i in 0..n {
        let r = uf.find(i);
        assert!(r < n, "invalid root index: {r}");
        let rr = uf.find(r);
        assert_eq!(r, rr, "find(root) should be idempotent");
        *counts.entry(r).or_insert(0) += 1;
    }

    for &root in counts.keys() {
        let root_size = uf.component_size(root);
        assert!(
            root_size > 0,
            "component_size should be positive for root {root}"
        );
        assert!(
            root_size <= n,
            "component_size should be <= n for root {root}"
        );

        // Consistency check: every member of this root reports the same size.
        for i in 0..n {
            if uf.find(i) == root {
                assert_eq!(
                    uf.component_size(i),
                    root_size,
                    "inconsistent component_size for member {i} in root {root}"
                );
            }
        }
    }

    assert_eq!(uf.component_count(), counts.len());
}

#[test]
fn test_rayon_bfs_k2_norm1e4() {
    let norm_bound = 10_000;
    let strip_height = 1000;
    let step_size = 2.0;
    let patience = 50;

    let (seq_result, par_result) = run_seq_and_par(norm_bound, strip_height, step_size, patience);

    assert_eq!(seq_result.origin_component_size, 92);
    assert_eq!(par_result.origin_component_size, 92);
}

#[test]
fn test_rayon_bfs_k3_norm1e5() {
    let norm_bound = 100_000;
    let strip_height = 1000;
    let step_size = 3.0;
    let patience = 50;

    let (seq_result, par_result) = run_seq_and_par(norm_bound, strip_height, step_size, patience);

    assert_eq!(seq_result.origin_component_size, 380);
    assert_eq!(par_result.origin_component_size, 380);
}

#[test]
#[ignore]
fn test_rayon_bfs_k5_norm1e7() {
    let norm_bound = 10_000_000;
    let strip_height = 1000;
    let step_size = 5.099;
    let patience = 100;

    let (seq_result, par_result) = run_seq_and_par(norm_bound, strip_height, step_size, patience);

    assert_eq!(seq_result.origin_component_size, 331_779);
    assert_eq!(par_result.origin_component_size, 331_779);
}
