use crate::math::GaussianInt;

/// Labeled connected-component decomposition of a set of lattice points.
#[derive(Debug, Clone)]
pub struct ConnectedComponents {
    pub labels: Vec<usize>,
    pub vertices: Vec<GaussianInt>,
}

/// Computes connected components for flood-filled or sieve-derived graphs.
#[derive(Debug, Default)]
pub struct ComponentLabeler;

impl ComponentLabeler {
    /// Labels each input point with a component identifier.
    pub fn compute(&self, _points: &[GaussianInt]) -> ConnectedComponents {
        // TODO: Implement component labeling and stable component ordering.
        todo!("Worker 19-21: implement ComponentLabeler::compute")
    }
}
