use bitvec::vec::BitVec;

/// Configuration for generating Gaussian-prime occupancy data.
#[derive(Debug, Clone, Copy)]
pub struct SieveConfig {
    pub radius: u32,
}

/// Output of a sieve pass over a bounded Gaussian integer region.
#[derive(Debug, Clone)]
pub struct SieveResult {
    pub radius: u32,
    pub occupancy: BitVec,
}

/// Contract for sieve engines that produce Gaussian-prime occupancy maps.
pub trait Sieve {
    /// Executes the sieve for the provided configuration.
    fn run(&self, config: &SieveConfig) -> SieveResult;
}

/// Placeholder sieve implementation used until real algorithms land.
#[derive(Debug, Default)]
pub struct StubSieve;

impl Sieve for StubSieve {
    fn run(&self, _config: &SieveConfig) -> SieveResult {
        // TODO: Implement concrete sieve engine and populate occupancy map.
        todo!("Worker 22-24: implement sieve engine")
    }
}
