use crate::math::GaussianInt;

/// Aggregated moat metrics used by the HUD and reporting output.
#[derive(Debug, Clone, Copy, Default)]
pub struct MoatStats {
    pub reachable_count: usize,
    pub frontier_count: usize,
    pub max_distance: f64,
}

/// Computes derived statistics from moat traversal outputs.
#[derive(Debug, Default)]
pub struct StatsComputer;

impl StatsComputer {
    /// Computes summary statistics for a list of reachable points.
    pub fn compute(&self, _points: &[GaussianInt]) -> MoatStats {
        // TODO: Implement robust statistical summaries and distance histograms.
        todo!("Worker 19-21: implement StatsComputer::compute")
    }
}
