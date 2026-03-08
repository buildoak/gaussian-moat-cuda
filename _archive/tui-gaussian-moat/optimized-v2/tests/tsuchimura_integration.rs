use tui_gaussian_moat_optimized::compute::prime_stream::PrimeStream;
use tui_gaussian_moat_optimized::compute::tsuchimura_bfs::TsuchimuraBfs;

fn run_moat(step_size: f64, norm_bound: u64) -> tui_gaussian_moat_optimized::compute::tsuchimura_bfs::TsuchimuraResult {
    let stream = PrimeStream::new(norm_bound);
    let mut bfs = TsuchimuraBfs::new(step_size);
    bfs.process_stream(stream)
}

/// Tsuchimura paper Table (page 2): k=sqrt(2), farthest 11+4i, size 14
#[test]
fn test_tsuchimura_k_sqrt2() {
    let result = run_moat(2.0_f64.sqrt(), 200);
    assert!(result.trapped, "k=sqrt(2) should find a moat");
    assert_eq!(
        result.origin_component_size, 14,
        "k=sqrt(2) component size should be 14, got {}",
        result.origin_component_size
    );
    assert_eq!(
        result.farthest_point,
        (11, 4),
        "k=sqrt(2) farthest should be 11+4i, got {}+{}i",
        result.farthest_point.0,
        result.farthest_point.1
    );
}

/// Tsuchimura paper Table: k=sqrt(4)=2, farthest 42+17i, size 92
#[test]
fn test_tsuchimura_k_sqrt4() {
    let result = run_moat(2.0, 3_000);
    assert!(result.trapped, "k=sqrt(4) should find a moat");
    assert_eq!(
        result.origin_component_size, 92,
        "k=sqrt(4) component size should be 92, got {}",
        result.origin_component_size
    );
    assert_eq!(
        result.farthest_point,
        (42, 17),
        "k=sqrt(4) farthest should be 42+17i, got {}+{}i",
        result.farthest_point.0,
        result.farthest_point.1
    );
}

/// Tsuchimura paper Table: k=sqrt(8), farthest 84+41i, size 380
#[test]
fn test_tsuchimura_k_sqrt8() {
    let result = run_moat(8.0_f64.sqrt(), 15_000);
    assert!(result.trapped, "k=sqrt(8) should find a moat");
    assert_eq!(
        result.origin_component_size, 380,
        "k=sqrt(8) component size should be 380, got {}",
        result.origin_component_size
    );
    assert_eq!(
        result.farthest_point,
        (84, 41),
        "k=sqrt(8) farthest should be 84+41i, got {}+{}i",
        result.farthest_point.0,
        result.farthest_point.1
    );
}

/// Tsuchimura paper Table: k=sqrt(10), farthest 976+311i, size 31221
#[test]
fn test_tsuchimura_k_sqrt10() {
    let result = run_moat(10.0_f64.sqrt(), 2_000_000);
    assert!(result.trapped, "k=sqrt(10) should find a moat");
    assert_eq!(
        result.origin_component_size, 31_221,
        "k=sqrt(10) component size should be 31221, got {}",
        result.origin_component_size
    );
    assert_eq!(
        result.farthest_point,
        (976, 311),
        "k=sqrt(10) farthest should be 976+311i, got {}+{}i",
        result.farthest_point.0,
        result.farthest_point.1
    );
}
