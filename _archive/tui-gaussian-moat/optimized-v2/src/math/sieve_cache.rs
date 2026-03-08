use std::collections::HashMap;

use super::sieve::{SieveConfig, SieveResult};

/// Cache layer for storing serialized sieve outputs by configuration key.
#[derive(Debug, Default)]
pub struct SieveCache {
    entries: HashMap<u32, Vec<u8>>,
}

impl SieveCache {
    /// Creates an empty sieve cache.
    pub fn new() -> Self {
        Self::default()
    }

    /// Looks up a cached sieve result for the provided configuration.
    pub fn get(&self, _config: &SieveConfig) -> Option<SieveResult> {
        let _ = &self.entries;
        // TODO: Deserialize cached payload using bincode and return typed result.
        todo!("Worker 22-24: implement SieveCache::get")
    }

    /// Inserts a sieve result into the cache.
    pub fn insert(&mut self, _config: &SieveConfig, _result: &SieveResult) {
        let _ = &mut self.entries;
        // TODO: Serialize and store result by configuration key.
        todo!("Worker 22-24: implement SieveCache::insert")
    }
}
