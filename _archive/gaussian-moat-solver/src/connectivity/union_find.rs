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

/// Lock-free concurrent Union-Find (disjoint-set) with path-splitting and union-by-rank.
///
/// Uses packed (parent, rank) in AtomicU64 for CAS operations.
/// This is a proven lock-free data structure that should not be modified.
pub struct ConcurrentUnionFind {
    nodes: Vec<AtomicU64>,
    len: AtomicUsize,
    components: AtomicUsize,
}

impl ConcurrentUnionFind {
    /// Create a lock-free UF with fixed capacity.
    ///
    /// All slots are initially inactive; call `make_set` to claim ids.
    pub fn new(capacity: usize) -> Self {
        assert!(
            capacity <= u32::MAX as usize,
            "capacity exceeds u32::MAX (parent index packing limit)"
        );

        let mut nodes = Vec::with_capacity(capacity);

        for i in 0..capacity {
            nodes.push(AtomicU64::new(pack(i as u32, 0)));
        }

        Self {
            nodes,
            len: AtomicUsize::new(0),
            components: AtomicUsize::new(0),
        }
    }

    /// Claim a new element id and initialize it as a singleton component.
    /// Returns the component ID.
    pub fn make_set(&self) -> usize {
        let id = self.len.fetch_add(1, Ordering::Relaxed);
        assert!(
            id < self.nodes.len(),
            "ConcurrentUnionFind capacity exceeded"
        );

        self.nodes[id].store(pack(id as u32, 0), Ordering::Relaxed);
        self.components.fetch_add(1, Ordering::Relaxed);

        id
    }

    /// Find root using lock-free path splitting.
    /// Returns the root with path-splitting optimization.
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

    /// Union two elements by rank. Returns the new root.
    pub fn union(&self, x: usize, y: usize) -> usize {
        loop {
            let rx = self.find(x);
            let ry = self.find(y);

            if rx == ry {
                return rx;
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
                if ranks_equal {
                    let _ = self.nodes[hi].compare_exchange_weak(
                        pack(hi as u32, hi_rank),
                        pack(hi as u32, hi_rank.saturating_add(1)),
                        Ordering::Relaxed,
                        Ordering::Relaxed,
                    );
                }

                self.components.fetch_sub(1, Ordering::Relaxed);
                return hi;
            }
        }
    }

    /// Check if two elements are in the same set.
    pub fn same_set(&self, x: usize, y: usize) -> bool {
        self.find(x) == self.find(y)
    }

    /// Approximate number of components.
    pub fn component_count(&self) -> usize {
        self.components.load(Ordering::Relaxed)
    }

    /// Number of currently claimed elements.
    pub fn len(&self) -> usize {
        self.len.load(Ordering::Relaxed)
    }

    /// Check if the union-find is empty.
    pub fn is_empty(&self) -> bool {
        self.len() == 0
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
        let a = uf.make_set();
        let b = uf.make_set();
        let c = uf.make_set();

        assert_eq!(uf.len(), 3);
        assert_eq!(uf.component_count(), 3);

        assert!(!uf.same_set(a, b));
        let root1 = uf.union(a, b);
        assert!(uf.same_set(a, b));

        let root2 = uf.union(b, c);
        assert!(uf.same_set(a, c));
        assert!(uf.same_set(b, c));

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
        for _ in 0..32 {
            ids.push(uf.make_set());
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
    fn test_same_set() {
        let uf = ConcurrentUnionFind::new(16);
        let a = uf.make_set();
        let b = uf.make_set();
        let c = uf.make_set();
        let d = uf.make_set();

        assert!(!uf.same_set(a, b));
        assert!(!uf.same_set(c, d));

        uf.union(a, b);
        assert!(uf.same_set(a, b));
        assert!(!uf.same_set(a, c));

        uf.union(c, d);
        assert!(uf.same_set(c, d));
        assert!(!uf.same_set(a, c));

        uf.union(a, c);
        assert!(uf.same_set(a, c));
        assert!(uf.same_set(b, d));
        assert_eq!(uf.component_count(), 1);
    }

    #[test]
    fn test_union_returns_root() {
        let uf = ConcurrentUnionFind::new(16);
        let a = uf.make_set();
        let b = uf.make_set();
        let c = uf.make_set();

        let root1 = uf.union(a, b);
        let root2 = uf.union(root1, c);

        assert_eq!(uf.find(a), root2);
        assert_eq!(uf.find(b), root2);
        assert_eq!(uf.find(c), root2);
    }

    #[test]
    fn test_path_compression() {
        let uf = ConcurrentUnionFind::new(16);
        let mut ids = Vec::new();

        // Create a chain: 0 -> 1 -> 2 -> 3 -> 4
        for _ in 0..5 {
            ids.push(uf.make_set());
        }

        for i in 0..4 {
            uf.union(ids[i], ids[i + 1]);
        }

        // All should have the same root after find operations
        let root = uf.find(ids[0]);
        for &id in &ids {
            assert_eq!(uf.find(id), root);
        }
    }

    #[test]
    fn test_empty() {
        let uf = ConcurrentUnionFind::new(16);
        assert!(uf.is_empty());
        assert_eq!(uf.len(), 0);
        assert_eq!(uf.component_count(), 0);

        let _a = uf.make_set();
        assert!(!uf.is_empty());
        assert_eq!(uf.len(), 1);
        assert_eq!(uf.component_count(), 1);
    }

    #[test]
    fn test_concurrent_unions() {
        let uf = Arc::new(ConcurrentUnionFind::new(1000));
        let mut ids = Vec::new();

        // Create elements
        for _ in 0..100 {
            ids.push(uf.make_set());
        }

        let ids = Arc::new(ids);
        let mut handles = Vec::new();

        // Spawn threads to perform concurrent unions
        for t in 0..4 {
            let uf_cloned = Arc::clone(&uf);
            let ids_cloned = Arc::clone(&ids);
            handles.push(thread::spawn(move || {
                for i in (t * 25)..((t + 1) * 25) {
                    if i + 25 < ids_cloned.len() {
                        uf_cloned.union(ids_cloned[i], ids_cloned[i + 25]);
                    }
                }
            }));
        }

        for h in handles {
            h.join().expect("thread panicked");
        }

        // Verify some elements are connected
        let root = uf.find(ids[0]);
        let connected_count = ids
            .iter()
            .map(|&id| uf.find(id))
            .filter(|&r| r == root)
            .count();

        // Should have at least some connections due to the union operations
        assert!(connected_count > 1);
    }
}
