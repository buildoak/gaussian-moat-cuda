use clap::Parser;

#[derive(Parser)]
#[command(name = "gaussian-moat-solver")]
#[command(about = "Gaussian prime moat solver - reproducing Tsuchimura's sqrt(36) result")]
struct Cli {
    /// k^2 value for moat search (e.g., 26 for sqrt(26))
    #[arg(short, long, default_value_t = 36)]
    k_squared: u64,

    /// Maximum norm bound
    #[arg(short, long)]
    norm_bound: Option<u64>,

    /// Run upper-bound variant
    #[arg(long)]
    upper_bound: bool,

    /// Starting distance for upper-bound search
    #[arg(long)]
    distance: Option<u64>,
}

fn main() {
    let cli = Cli::parse();
    println!("Gaussian Moat Solver");
    println!("k^2 = {}", cli.k_squared);
}
