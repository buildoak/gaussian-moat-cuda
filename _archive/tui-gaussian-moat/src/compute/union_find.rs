/// Weighted Union-Find with path compression, tracking component sizes and max norms.
pub struct UnionFind {
    parent: Vec<usize>,
    rank: Vec<usize>,
    size: Vec<usize>,
    max_norm: Vec<u64>,
    num_components: usize,
}

impl UnionFind {
    /// Create with n initial elements (each its own component), all with norm 0.
    pub fn new(n: usize) -> Self {
        Self {
            parent: (0..n).collect(),
            rank: vec![0; n],
            size: vec![1; n],
            max_norm: vec![0; n],
            num_components: n,
        }
    }

    /// Add a new element with given norm. Returns its id.
    pub fn add_with_norm(&mut self, norm: u64) -> usize {
        let id = self.parent.len();
        self.parent.push(id);
        self.rank.push(0);
        self.size.push(1);
        self.max_norm.push(norm);
        self.num_components += 1;
        id
    }

    /// Find root with path compression.
    pub fn find(&mut self, mut x: usize) -> usize {
        while self.parent[x] != x {
            self.parent[x] = self.parent[self.parent[x]]; // path halving
            x = self.parent[x];
        }
        x
    }

    /// Union by rank. Returns true if they were different components.
    pub fn union(&mut self, x: usize, y: usize) -> bool {
        let rx = self.find(x);
        let ry = self.find(y);
        if rx == ry {
            return false;
        }

        let (big, small) = if self.rank[rx] >= self.rank[ry] {
            (rx, ry)
        } else {
            (ry, rx)
        };
        self.parent[small] = big;
        self.size[big] += self.size[small];
        self.max_norm[big] = self.max_norm[big].max(self.max_norm[small]);
        if self.rank[big] == self.rank[small] {
            self.rank[big] += 1;
        }
        self.num_components -= 1;
        true
    }

    pub fn connected(&mut self, x: usize, y: usize) -> bool {
        self.find(x) == self.find(y)
    }

    pub fn component_size(&mut self, x: usize) -> usize {
        let r = self.find(x);
        self.size[r]
    }

    pub fn component_max_norm(&mut self, x: usize) -> u64 {
        let r = self.find(x);
        self.max_norm[r]
    }

    pub fn component_count(&self) -> usize {
        self.num_components
    }

    pub fn len(&self) -> usize {
        self.parent.len()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_basic() {
        let mut uf = UnionFind::new(5);
        assert_eq!(uf.component_count(), 5);
        uf.union(0, 1);
        assert_eq!(uf.component_count(), 4);
        assert!(uf.connected(0, 1));
        assert!(!uf.connected(0, 2));
        uf.union(2, 3);
        uf.union(1, 3);
        assert!(uf.connected(0, 3));
        assert_eq!(uf.component_count(), 2);
    }

    #[test]
    fn test_add_with_norm() {
        let mut uf = UnionFind::new(0);
        let a = uf.add_with_norm(100);
        let b = uf.add_with_norm(200);
        let c = uf.add_with_norm(50);
        assert_eq!(uf.component_max_norm(a), 100);
        uf.union(a, b);
        assert_eq!(uf.component_max_norm(a), 200);
        uf.union(a, c);
        assert_eq!(uf.component_max_norm(a), 200);
        assert_eq!(uf.component_size(a), 3);
    }

    #[test]
    fn test_path_compression() {
        let mut uf = UnionFind::new(100);
        for i in 0..99 {
            uf.union(i, i + 1);
        }
        assert_eq!(uf.component_count(), 1);
        assert_eq!(uf.component_size(50), 100);
    }
}
