use std::cmp::Ordering;
use std::fmt;
use std::hash::{Hash, Hasher};

/// A Gaussian prime with real and imaginary parts and precomputed norm.
#[derive(Clone, Copy, Debug)]
pub struct GaussianPrime {
    pub a: i32,
    pub b: i32,
    pub norm: u64,
}

impl GaussianPrime {
    /// Create a new Gaussian prime with auto-computed norm = a² + b².
    pub fn new(a: i32, b: i32) -> Self {
        let norm = (a as i64 * a as i64 + b as i64 * b as i64) as u64;
        Self { a, b, norm }
    }

    /// Calculate the squared distance to another Gaussian prime.
    pub fn distance_squared(&self, other: &Self) -> u64 {
        let da = self.a - other.a;
        let db = self.b - other.b;
        (da as i64 * da as i64 + db as i64 * db as i64) as u64
    }

    /// Get the norm (a² + b²) of this Gaussian prime.
    pub fn norm(&self) -> u64 {
        self.norm
    }

    /// Flip the real and imaginary parts (returns b + ai from a + bi).
    pub fn flip(&self) -> Self {
        Self::new(self.b, self.a)
    }

    /// Check if this prime is in the first octant (0 <= b <= a).
    pub fn is_in_first_octant(&self) -> bool {
        self.b >= 0 && self.b <= self.a
    }

    /// Return the complex conjugate (a, -b).
    pub fn conjugate(&self) -> Self {
        Self::new(self.a, -self.b)
    }

    /// Generate all associates (symmetries) of this Gaussian prime.
    /// Returns 8 associates for general position, 4 if on axis/diagonal.
    pub fn all_associates(&self) -> Vec<GaussianPrime> {
        let mut associates = Vec::new();

        // 8 symmetries: (±a, ±b) and (±b, ±a)
        let coords = [
            (self.a, self.b),
            (-self.a, self.b),
            (self.a, -self.b),
            (-self.a, -self.b),
            (self.b, self.a),
            (-self.b, self.a),
            (self.b, -self.a),
            (-self.b, -self.a),
        ];

        for &(x, y) in &coords {
            let prime = Self::new(x, y);
            if !associates
                .iter()
                .any(|p: &Self| p.a == prime.a && p.b == prime.b)
            {
                associates.push(prime);
            }
        }

        associates
    }
}

impl fmt::Display for GaussianPrime {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        if self.b == 0 {
            write!(f, "{}", self.a)
        } else if self.a == 0 {
            if self.b == 1 {
                write!(f, "i")
            } else if self.b == -1 {
                write!(f, "-i")
            } else {
                write!(f, "{}i", self.b)
            }
        } else if self.b == 1 {
            write!(f, "{}+i", self.a)
        } else if self.b == -1 {
            write!(f, "{}-i", self.a)
        } else if self.b > 0 {
            write!(f, "{}+{}i", self.a, self.b)
        } else {
            write!(f, "{}{}i", self.a, self.b)
        }
    }
}

impl PartialEq for GaussianPrime {
    fn eq(&self, other: &Self) -> bool {
        self.a == other.a && self.b == other.b
    }
}

impl Eq for GaussianPrime {}

impl Hash for GaussianPrime {
    fn hash<H: Hasher>(&self, state: &mut H) {
        self.a.hash(state);
        self.b.hash(state);
    }
}

impl PartialOrd for GaussianPrime {
    fn partial_cmp(&self, other: &Self) -> Option<Ordering> {
        Some(self.cmp(other))
    }
}

impl Ord for GaussianPrime {
    fn cmp(&self, other: &Self) -> Ordering {
        // Order by norm first, then a, then b
        self.norm
            .cmp(&other.norm)
            .then_with(|| self.a.cmp(&other.a))
            .then_with(|| self.b.cmp(&other.b))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_new_and_norm() {
        let p = GaussianPrime::new(3, 4);
        assert_eq!(p.a, 3);
        assert_eq!(p.b, 4);
        assert_eq!(p.norm, 25); // 3² + 4² = 9 + 16 = 25
    }

    #[test]
    fn test_distance_squared() {
        let p1 = GaussianPrime::new(0, 0);
        let p2 = GaussianPrime::new(3, 4);
        assert_eq!(p1.distance_squared(&p2), 25);

        let p3 = GaussianPrime::new(1, 1);
        let p4 = GaussianPrime::new(4, 5);
        assert_eq!(p3.distance_squared(&p4), 25); // (4-1)² + (5-1)² = 9 + 16 = 25
    }

    #[test]
    fn test_is_in_first_octant() {
        assert!(GaussianPrime::new(5, 3).is_in_first_octant()); // 0 <= 3 <= 5
        assert!(GaussianPrime::new(3, 3).is_in_first_octant()); // 0 <= 3 <= 3
        assert!(GaussianPrime::new(5, 0).is_in_first_octant()); // 0 <= 0 <= 5
        assert!(!GaussianPrime::new(3, 5).is_in_first_octant()); // 5 > 3
        assert!(!GaussianPrime::new(3, -1).is_in_first_octant()); // -1 < 0
    }

    #[test]
    fn test_conjugate() {
        let p = GaussianPrime::new(3, 4);
        let conj = p.conjugate();
        assert_eq!(conj.a, 3);
        assert_eq!(conj.b, -4);
        assert_eq!(conj.norm, 25);
    }

    #[test]
    fn test_all_associates() {
        let p = GaussianPrime::new(3, 2);
        let associates = p.all_associates();

        // Should have 8 unique associates
        assert_eq!(associates.len(), 8);

        // Check some expected associates
        assert!(associates.contains(&GaussianPrime::new(3, 2)));
        assert!(associates.contains(&GaussianPrime::new(-3, 2)));
        assert!(associates.contains(&GaussianPrime::new(3, -2)));
        assert!(associates.contains(&GaussianPrime::new(-3, -2)));
        assert!(associates.contains(&GaussianPrime::new(2, 3)));
        assert!(associates.contains(&GaussianPrime::new(-2, 3)));
        assert!(associates.contains(&GaussianPrime::new(2, -3)));
        assert!(associates.contains(&GaussianPrime::new(-2, -3)));
    }

    #[test]
    fn test_all_associates_on_axis() {
        let p = GaussianPrime::new(5, 0);
        let associates = p.all_associates();

        // Should have 4 unique associates for axis case
        assert_eq!(associates.len(), 4);
        assert!(associates.contains(&GaussianPrime::new(5, 0)));
        assert!(associates.contains(&GaussianPrime::new(-5, 0)));
        assert!(associates.contains(&GaussianPrime::new(0, 5)));
        assert!(associates.contains(&GaussianPrime::new(0, -5)));
    }

    #[test]
    fn test_all_associates_on_diagonal() {
        let p = GaussianPrime::new(3, 3);
        let associates = p.all_associates();

        // Should have 4 unique associates for diagonal case
        assert_eq!(associates.len(), 4);
        assert!(associates.contains(&GaussianPrime::new(3, 3)));
        assert!(associates.contains(&GaussianPrime::new(-3, 3)));
        assert!(associates.contains(&GaussianPrime::new(3, -3)));
        assert!(associates.contains(&GaussianPrime::new(-3, -3)));
    }

    #[test]
    fn test_display() {
        assert_eq!(format!("{}", GaussianPrime::new(0, 0)), "0");
        assert_eq!(format!("{}", GaussianPrime::new(5, 0)), "5");
        assert_eq!(format!("{}", GaussianPrime::new(0, 1)), "i");
        assert_eq!(format!("{}", GaussianPrime::new(0, -1)), "-i");
        assert_eq!(format!("{}", GaussianPrime::new(0, 3)), "3i");
        assert_eq!(format!("{}", GaussianPrime::new(0, -3)), "-3i");
        assert_eq!(format!("{}", GaussianPrime::new(3, 1)), "3+i");
        assert_eq!(format!("{}", GaussianPrime::new(3, -1)), "3-i");
        assert_eq!(format!("{}", GaussianPrime::new(3, 4)), "3+4i");
        assert_eq!(format!("{}", GaussianPrime::new(3, -4)), "3-4i");
    }

    #[test]
    fn test_equality() {
        let p1 = GaussianPrime::new(3, 4);
        let p2 = GaussianPrime::new(3, 4);
        let p3 = GaussianPrime::new(3, 5);

        assert_eq!(p1, p2);
        assert_ne!(p1, p3);
    }

    #[test]
    fn test_ordering() {
        let p1 = GaussianPrime::new(1, 1); // norm = 2
        let p2 = GaussianPrime::new(2, 0); // norm = 4
        let p3 = GaussianPrime::new(0, 2); // norm = 4
        let p4 = GaussianPrime::new(2, 1); // norm = 5

        // Order by norm first
        assert!(p1 < p2);
        assert!(p2 < p4);

        // Same norm: order by a, then b
        assert!(p3 < p2); // 0 < 2
    }

    #[test]
    fn test_hash() {
        use std::collections::HashSet;

        let p1 = GaussianPrime::new(3, 4);
        let p2 = GaussianPrime::new(3, 4);
        let p3 = GaussianPrime::new(4, 3);

        let mut set = HashSet::new();
        set.insert(p1);
        set.insert(p2); // Should not increase size
        set.insert(p3);

        assert_eq!(set.len(), 2);
        assert!(set.contains(&p1));
        assert!(set.contains(&p3));
    }
}
