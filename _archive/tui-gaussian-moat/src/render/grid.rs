/// Terminal cells are roughly 2:1 aspect ratio (taller than wide).
const CELL_ASPECT_RATIO: f64 = 2.0;

/// Viewport represents the visible window into the Gaussian integer plane.
#[derive(Debug, Clone, Copy)]
pub struct Viewport {
    pub center_re: f64,
    pub center_im: f64,
    pub zoom: f64,
    pub term_width: u16,
    pub term_height: u16,
}

impl Viewport {
    pub fn new(
        center_re: f64,
        center_im: f64,
        zoom: f64,
        term_width: u16,
        term_height: u16,
    ) -> Self {
        Self {
            center_re,
            center_im,
            zoom,
            term_width,
            term_height,
        }
    }

    /// Convert complex plane coords to screen (col, row). Returns None if outside viewport.
    /// Screen: (0,0) top-left, col increases right, row increases down.
    /// Complex: re increases right, im increases UP.
    pub fn complex_to_screen(&self, re: f64, im: f64) -> Option<(u16, u16)> {
        let dx = re - self.center_re;
        let dy = im - self.center_im;
        let screen_x = (self.term_width as f64 / 2.0) + dx * self.zoom;
        let screen_y = (self.term_height as f64 / 2.0) - dy * self.zoom / CELL_ASPECT_RATIO;

        if screen_x < 0.0
            || screen_x >= self.term_width as f64
            || screen_y < 0.0
            || screen_y >= self.term_height as f64
        {
            return None;
        }
        Some((screen_x as u16, screen_y as u16))
    }

    /// Inverse: screen position to complex plane coords.
    pub fn screen_to_complex(&self, col: u16, row: u16) -> (f64, f64) {
        let re = self.center_re + (col as f64 - self.term_width as f64 / 2.0) / self.zoom;
        let im = self.center_im
            - (row as f64 - self.term_height as f64 / 2.0) * CELL_ASPECT_RATIO / self.zoom;
        (re, im)
    }

    /// Pan by screen-pixel deltas.
    pub fn pan(&mut self, dx_pixels: f64, dy_pixels: f64) {
        self.center_re += dx_pixels / self.zoom;
        self.center_im -= dy_pixels * CELL_ASPECT_RATIO / self.zoom;
    }

    /// Zoom centered on a screen position.
    pub fn zoom_at(&mut self, factor: f64, screen_col: u16, screen_row: u16) {
        let (re, im) = self.screen_to_complex(screen_col, screen_row);
        self.zoom *= factor;
        // Adjust center so (re, im) stays at (screen_col, screen_row)
        self.center_re = re - (screen_col as f64 - self.term_width as f64 / 2.0) / self.zoom;
        self.center_im = im
            + (screen_row as f64 - self.term_height as f64 / 2.0) * CELL_ASPECT_RATIO / self.zoom;
    }

    /// Integer coordinate range visible in viewport.
    pub fn visible_range(&self) -> (i64, i64, i64, i64) {
        let (re_min, im_max) = self.screen_to_complex(0, 0);
        let (re_max, im_min) = self.screen_to_complex(
            self.term_width.saturating_sub(1),
            self.term_height.saturating_sub(1),
        );
        (
            re_min.floor() as i64,
            re_max.ceil() as i64,
            im_min.floor() as i64,
            im_max.ceil() as i64,
        )
    }
}

#[cfg(test)]
mod tests {
    use super::Viewport;

    #[test]
    fn round_trip_complex_screen_complex_stays_in_same_cell() {
        let vp = Viewport::new(1.0, -2.0, 12.0, 120, 40);
        let points = [(1.0, -2.0), (2.25, -1.5), (-0.5, -3.25), (4.1, 0.3)];

        for (re, im) in points {
            let (col, row) = vp
                .complex_to_screen(re, im)
                .expect("point should be visible in viewport");
            let (re2, im2) = vp.screen_to_complex(col, row);
            let (col2, row2) = vp
                .complex_to_screen(re2, im2)
                .expect("inverse-mapped point should stay visible");
            assert_eq!((col2, row2), (col, row));
        }
    }

    #[test]
    fn center_maps_to_screen_center() {
        let vp = Viewport::new(3.0, 7.0, 20.0, 100, 60);
        assert_eq!(
            vp.complex_to_screen(vp.center_re, vp.center_im),
            Some((50, 30))
        );
    }

    #[test]
    fn zoom_in_reduces_visible_range() {
        let mut vp = Viewport::new(0.0, 0.0, 10.0, 100, 40);
        let before = vp.visible_range();
        vp.zoom_at(2.0, vp.term_width / 2, vp.term_height / 2);
        let after = vp.visible_range();

        let before_re_span = before.1 - before.0;
        let before_im_span = before.3 - before.2;
        let after_re_span = after.1 - after.0;
        let after_im_span = after.3 - after.2;

        assert!(after_re_span < before_re_span);
        assert!(after_im_span < before_im_span);
    }

    #[test]
    fn pan_shifts_center() {
        let mut vp = Viewport::new(0.0, 0.0, 10.0, 80, 24);
        vp.pan(20.0, -10.0);

        assert!((vp.center_re - 2.0).abs() < 1e-9);
        assert!((vp.center_im - 2.0).abs() < 1e-9);
    }
}
