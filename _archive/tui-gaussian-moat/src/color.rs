use ratatui::style::Color;

pub const BACKGROUND: Color = Color::Rgb(10, 10, 20);
pub const GRID_LINE: Color = Color::Rgb(30, 30, 50);
pub const AXIS: Color = Color::Rgb(60, 60, 80);
pub const ORIGIN: Color = Color::Rgb(255, 255, 0);

/// Blue-to-white gradient based on norm.
pub fn norm_to_color(norm: u64, max_norm: u64) -> Color {
    if max_norm == 0 {
        return Color::Rgb(0, 0, 180);
    }
    let t = (norm as f64 / max_norm as f64).min(1.0);
    let r = (t * 255.0) as u8;
    let g = (t * 255.0) as u8;
    let b = (180.0 + t * 75.0) as u8;
    Color::Rgb(r, g, b)
}

/// Distinct colors for connected components using golden angle.
pub fn component_to_color(component_id: usize) -> Color {
    let hue = ((component_id as f64) * 137.508) % 360.0;
    let (r, g, b) = hsl_to_rgb(hue, 0.7, 0.55);
    Color::Rgb(r, g, b)
}

/// Red for wide moats, green for narrow.
pub fn moat_width_to_color(width: f64) -> Color {
    if width < 2.0 {
        Color::Rgb(0, 200, 0)
    } else if width < 5.0 {
        let t = (width - 2.0) / 3.0;
        let r = (t * 255.0) as u8;
        let g = ((1.0 - t) * 200.0) as u8;
        Color::Rgb(r, g, 0)
    } else {
        Color::Rgb(255, 0, 0)
    }
}

/// BFS frontier pulse color.
pub fn frontier_color(tick: u64) -> Color {
    let phase = ((tick % 60) as f64 / 60.0 * std::f64::consts::TAU).sin();
    let brightness = ((0.5 + 0.5 * phase) * 255.0) as u8;
    Color::Rgb(0, brightness, brightness)
}

fn hsl_to_rgb(h: f64, s: f64, l: f64) -> (u8, u8, u8) {
    let c = (1.0 - (2.0 * l - 1.0).abs()) * s;
    let h_prime = h / 60.0;
    let x = c * (1.0 - (h_prime % 2.0 - 1.0).abs());
    let (r1, g1, b1) = match h_prime as u32 {
        0 => (c, x, 0.0),
        1 => (x, c, 0.0),
        2 => (0.0, c, x),
        3 => (0.0, x, c),
        4 => (x, 0.0, c),
        _ => (c, 0.0, x),
    };
    let m = l - c / 2.0;
    (
        ((r1 + m) * 255.0) as u8,
        ((g1 + m) * 255.0) as u8,
        ((b1 + m) * 255.0) as u8,
    )
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn norm_to_color_handles_zero_max_norm() {
        assert_eq!(norm_to_color(10, 0), Color::Rgb(0, 0, 180));
    }

    #[test]
    fn norm_to_color_spans_blue_to_white() {
        assert_eq!(norm_to_color(0, 100), Color::Rgb(0, 0, 180));
        assert_eq!(norm_to_color(100, 100), Color::Rgb(255, 255, 255));
        assert_eq!(norm_to_color(200, 100), Color::Rgb(255, 255, 255));
    }

    #[test]
    fn component_to_color_is_deterministic_and_distinct() {
        let c0 = component_to_color(0);
        let c1 = component_to_color(1);
        let c0_again = component_to_color(0);
        assert_eq!(c0, c0_again);
        assert_ne!(c0, c1);
    }

    #[test]
    fn moat_width_to_color_thresholds_and_gradient() {
        assert_eq!(moat_width_to_color(1.5), Color::Rgb(0, 200, 0));
        assert_eq!(moat_width_to_color(3.5), Color::Rgb(127, 100, 0));
        assert_eq!(moat_width_to_color(5.0), Color::Rgb(255, 0, 0));
        assert_eq!(moat_width_to_color(10.0), Color::Rgb(255, 0, 0));
    }

    #[test]
    fn frontier_color_pulses_expected_brightness() {
        assert_eq!(frontier_color(0), Color::Rgb(0, 127, 127));
        assert_eq!(frontier_color(15), Color::Rgb(0, 255, 255));
        assert_eq!(frontier_color(45), Color::Rgb(0, 0, 0));
    }

    #[test]
    fn hsl_to_rgb_produces_expected_primaries() {
        assert_eq!(hsl_to_rgb(0.0, 1.0, 0.5), (255, 0, 0));
        assert_eq!(hsl_to_rgb(120.0, 1.0, 0.5), (0, 255, 0));
        assert_eq!(hsl_to_rgb(240.0, 1.0, 0.5), (0, 0, 255));
    }
}
