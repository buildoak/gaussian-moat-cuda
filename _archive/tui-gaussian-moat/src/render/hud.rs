use crate::moat::MoatStats;

/// Renders heads-up display metrics and status indicators.
#[derive(Debug, Default)]
pub struct HudRenderer;

impl HudRenderer {
    /// Creates HUD lines from the current moat statistics snapshot.
    pub fn render_hud(&self, _stats: MoatStats) -> Vec<String> {
        // TODO: Implement HUD layout and value formatting.
        todo!("Worker 19-21: implement HudRenderer::render_hud")
    }
}
