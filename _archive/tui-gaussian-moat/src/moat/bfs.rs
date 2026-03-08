use crate::math::GaussianInt;

/// Inputs for BFS flood fill over the Gaussian-prime moat map.
#[derive(Debug, Clone)]
pub struct BfsInput {
    pub origin: GaussianInt,
    pub radius: u32,
}

/// Output produced by a BFS flood fill traversal.
#[derive(Debug, Clone)]
pub struct BfsResult {
    pub reachable: Vec<GaussianInt>,
}

/// Performs breadth-first flood fill on lattice connectivity data.
#[derive(Debug, Default)]
pub struct BfsEngine;

impl BfsEngine {
    /// Executes flood fill from the provided origin.
    pub fn flood_fill(&self, _input: &BfsInput) -> BfsResult {
        // TODO: Worker 19-21 will implement BFS traversal logic.
        todo!("Worker 19-21: implement BfsEngine::flood_fill")
    }
}
