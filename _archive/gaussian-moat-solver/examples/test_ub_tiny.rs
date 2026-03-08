use gaussian_moat_solver::runner::upper_bound::UpperBoundRunner;
fn main() {
    let runner = UpperBoundRunner::new(20);
    for d in [100, 500, 1000, 2000, 3000, 4000, 4312, 4313, 5000] {
        let result = runner.probe(d);
        let max_d = (result.max_norm_reached as f64).sqrt();
        println!("D={:>5}: moat={} max_d={:.1} primes={}", d, result.moat_found, max_d, result.primes_processed);
    }
}
