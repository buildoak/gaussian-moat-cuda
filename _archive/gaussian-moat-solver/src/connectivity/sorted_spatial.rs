use rustc_hash::FxHashMap;

/// Spatial index for exact Morton-key lookups.
/// Uses a hash table for O(1) average insert/lookup.
pub struct SortedSpatialIndex {
    /// Morton key -> node ID mapping
    map: FxHashMap<u64, u32>,
}

impl SortedSpatialIndex {
    pub fn new() -> Self {
        Self {
            map: FxHashMap::default(),
        }
    }

    /// Insert a single entry. O(1) average.
    #[inline]
    pub fn insert(&mut self, key: u64, node_id: u32) {
        self.map.insert(key, node_id);
    }

    /// Batch insert multiple entries.
    pub fn batch_insert(&mut self, entries: &[(u64, u32)]) {
        for &(key, node_id) in entries {
            self.map.insert(key, node_id);
        }
    }

    /// Lookup node_id for a Morton key. O(1) average.
    #[inline]
    pub fn lookup(&self, key: u64) -> Option<u32> {
        self.map.get(&key).copied()
    }

    /// Remove entries with node_id < threshold.
    pub fn evict_below(&mut self, min_node_id: u32) {
        self.map.retain(|_, node_id| *node_id >= min_node_id);
    }

    /// Number of active entries.
    pub fn len(&self) -> usize {
        self.map.len()
    }

    /// Get iterator over all keys (for Bloom filter rebuild).
    pub fn keys(&self) -> impl Iterator<Item = &u64> {
        self.map.keys()
    }

    pub fn is_empty(&self) -> bool {
        self.map.is_empty()
    }
}

impl Default for SortedSpatialIndex {
    fn default() -> Self {
        Self::new()
    }
}
