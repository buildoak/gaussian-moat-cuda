use std::sync::atomic::{AtomicU64, AtomicUsize, Ordering};

#[inline]
fn pack(parent: u32, rank: u32) -> u64 {
    ((parent as u64) << 32) | (rank as u64)
}

#[inline]
fn unpack_parent(v: u64) -> u32 {
    (v >> 32) as u32
}

#[inline]
fn unpack_rank(v: u64) -> u32 {
    v as u32
}

/// Lock-free concurrent Union-Find (disjoint-set) with per-component size and max norm.
///
/// `new(capacity)` pre-allocates storage for up to `capacity` elements.
/// Elements are claimed with `add_with_norm`.
pub struct ConcurrentUnionFind {
    nodes: Vec<AtomicU64>,
    sizes: Vec<AtomicU64>,
    max_norms: Vec<AtomicU64>,
    len: AtomicUsize,
    components: AtomicUsize,
}

impl ConcurrentUnionFind {
    /// Create a lock-free UF with fixed capacity.
    ///
    /// All slots are initially inactive; call `add_with_norm` to claim ids.
    pub fn new(capacity: usize) -> Self {
        assert!(
            capacity <= u32::MAX as usize,
            "capacity exceeds u32::MAX (parent index packing limit)"
        );

        let mut nodes = Vec::with_capacity(capacity);
        let mut sizes = Vec::with_capacity(capacity);
        let mut max_norms = Vec::with_capacity(capacity);

        for i in 0..capacity {
            nodes.push(AtomicU64::new(pack(i as u32, 0)));
            sizes.push(AtomicU64::new(0));
            max_norms.push(AtomicU64::new(0));
        }

        Self {
            nodes,
            sizes,
            max_norms,
            len: AtomicUsize::new(0),
            components: AtomicUsize::new(0),
        }
    }

    /// Claim a new element id and initialize it as a singleton component.
    pub fn add_with_norm(&self, norm: u64) -> usize {
        let id = self.len.fetch_add(1, Ordering::Relaxed);
        assert!(
            id < self.nodes.len(),
            "ConcurrentUnionFind capacity exceeded"
        );

        self.nodes[id].store(pack(id as u32, 0), Ordering::Relaxed);
        self.sizes[id].store(1, Ordering::Relaxed);
        self.max_norms[id].store(norm, Ordering::Relaxed);
        self.components.fetch_add(1, Ordering::Relaxed);

        id
    }

    /// Find root using lock-free path splitting.
    pub fn find(&self, mut x: usize) -> usize {
        loop {
            let node = self.nodes[x].load(Ordering::Relaxed);
            let parent = unpack_parent(node) as usize;

            if parent == x {
                return x;
            }

            let parent_node = self.nodes[parent].load(Ordering::Relaxed);
            let grandparent = unpack_parent(parent_node) as usize;
            let rank = unpack_rank(node);
            let new_node = pack(grandparent as u32, rank);

            let _ = self.nodes[x].compare_exchange_weak(
                node,
                new_node,
                Ordering::Relaxed,
                Ordering::Relaxed,
            );

            x = grandparent;
        }
    }

    /// Union two elements by rank. Returns true iff two different components were merged.
    pub fn union(&self, x: usize, y: usize) -> bool {
        loop {
            let rx = self.find(x);
            let ry = self.find(y);

            if rx == ry {
                return false;
            }

            let vx = self.nodes[rx].load(Ordering::Relaxed);
            let vy = self.nodes[ry].load(Ordering::Relaxed);

            if unpack_parent(vx) as usize != rx || unpack_parent(vy) as usize != ry {
                continue;
            }

            let rank_x = unpack_rank(vx);
            let rank_y = unpack_rank(vy);

            let (lo, lo_rank, hi, hi_rank, ranks_equal) = if rank_x < rank_y {
                (rx, rank_x, ry, rank_y, false)
            } else if rank_x > rank_y {
                (ry, rank_y, rx, rank_x, false)
            } else if rx < ry {
                (rx, rank_x, ry, rank_y, true)
            } else {
                (ry, rank_y, rx, rank_x, true)
            };

            let expected = pack(lo as u32, lo_rank);
            let desired = pack(hi as u32, lo_rank);

            if self.nodes[lo]
                .compare_exchange_weak(expected, desired, Ordering::Relaxed, Ordering::Relaxed)
                .is_ok()
            {
                let lo_size = self.sizes[lo].load(Ordering::Relaxed);
                self.sizes[hi].fetch_add(lo_size, Ordering::Relaxed);

                let lo_max = self.max_norms[lo].load(Ordering::Relaxed);
                loop {
                    let cur_hi_max = self.max_norms[hi].load(Ordering::Relaxed);
                    if lo_max <= cur_hi_max {
                        break;
                    }
                    if self.max_norms[hi]
                        .compare_exchange_weak(
                            cur_hi_max,
                            lo_max,
                            Ordering::Relaxed,
                            Ordering::Relaxed,
                        )
                        .is_ok()
                    {
                        break;
                    }
                }

                if ranks_equal {
                    let _ = self.nodes[hi].compare_exchange_weak(
                        pack(hi as u32, hi_rank),
                        pack(hi as u32, hi_rank.saturating_add(1)),
                        Ordering::Relaxed,
                        Ordering::Relaxed,
                    );
                }

                self.components.fetch_sub(1, Ordering::Relaxed);
                return true;
            }
        }
    }

    /// Size of the component containing `x` (approximate during concurrent operations).
    pub fn component_size(&self, x: usize) -> usize {
        let r = self.find(x);
        self.sizes[r].load(Ordering::Relaxed) as usize
    }

    /// Recompute exact component size by scanning all elements.
    /// Call after all concurrent unions are complete for exact results.
    pub fn exact_component_size(&self, x: usize) -> usize {
        let root = self.find(x);
        let len = self.len.load(Ordering::Relaxed);
        let mut count = 0usize;
        for i in 0..len {
            if self.find(i) == root {
                count += 1;
            }
        }
        count
    }

    /// Recompute exact max norm by scanning all elements in the component.
    /// Call after all concurrent unions are complete for exact results.
    pub fn exact_component_max_norm(&self, x: usize) -> u64 {
        let root = self.find(x);
        let len = self.len.load(Ordering::Relaxed);
        let mut max_n = 0u64;
        for i in 0..len {
            if self.find(i) == root {
                let norm = self.max_norms[i].load(Ordering::Relaxed);
                if norm > max_n {
                    max_n = norm;
                }
            }
        }
        max_n
    }

    /// Maximum norm among elements in the component containing `x` (approximate during concurrent operations).
    pub fn component_max_norm(&self, x: usize) -> u64 {
        let r = self.find(x);
        self.max_norms[r].load(Ordering::Relaxed)
    }

    /// Approximate number of components (exact for successful/failed union semantics used here).
    pub fn component_count(&self) -> usize {
        self.components.load(Ordering::Relaxed)
    }

    /// Number of currently claimed elements.
    pub fn len(&self) -> usize {
        self.len.load(Ordering::Relaxed)
    }
}

#[cfg(test)]
mod tests {
    use super::ConcurrentUnionFind;
    use std::sync::Arc;
    use std::thread;

    #[test]
    fn test_basic() {
        let uf = ConcurrentUnionFind::new(16);
        let a = uf.add_with_norm(10);
        let b = uf.add_with_norm(20);
        let c = uf.add_with_norm(30);

        assert_eq!(uf.len(), 3);
        assert_eq!(uf.component_count(), 3);

        assert!(uf.union(a, b));
        assert!(!uf.union(a, b));
        assert!(uf.union(b, c));

        let ra = uf.find(a);
        let rb = uf.find(b);
        let rc = uf.find(c);

        assert_eq!(ra, rb);
        assert_eq!(rb, rc);
        assert_eq!(uf.component_count(), 1);
    }

    #[test]
    fn test_concurrent_find() {
        let uf = Arc::new(ConcurrentUnionFind::new(64));
        let mut ids = Vec::new();
        for i in 0..32 {
            ids.push(uf.add_with_norm(i as u64));
        }

        for i in 1..ids.len() {
            uf.union(ids[0], ids[i]);
        }

        let expected_root = uf.find(ids[0]);
        let mut handles = Vec::new();

        for _ in 0..8 {
            let uf_cloned = Arc::clone(&uf);
            let ids_cloned = ids.clone();
            handles.push(thread::spawn(move || {
                for _ in 0..5000 {
                    for &id in &ids_cloned {
                        let r = uf_cloned.find(id);
                        assert_eq!(r, expected_root);
                    }
                }
            }));
        }

        for h in handles {
            h.join().expect("thread panicked");
        }
    }

    #[test]
    fn test_sizes_and_norms() {
        let uf = ConcurrentUnionFind::new(16);
        let a = uf.add_with_norm(7);
        let b = uf.add_with_norm(50);
        let c = uf.add_with_norm(12);
        let d = uf.add_with_norm(100);

        assert!(uf.union(a, b));
        assert!(uf.union(c, d));
        assert!(uf.union(a, c));

        assert_eq!(uf.component_size(a), 4);
        assert_eq!(uf.component_size(d), 4);
        assert_eq!(uf.component_max_norm(b), 100);
        assert_eq!(uf.component_max_norm(c), 100);
        assert_eq!(uf.component_count(), 1);
    }
}
