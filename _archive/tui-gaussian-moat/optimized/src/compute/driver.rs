use std::fs;
use std::path::PathBuf;
use std::time::{Duration, Instant};

use super::bitmap::OctantBitmap;
use super::gaussian_gen::generate_gaussian_primes;
use super::rational_sieve::SegmentedSieve;

pub struct PipelineConfig {
    pub norm_bound: u64,
    pub cache_dir: Option<PathBuf>,
}

pub struct PipelineResult {
    pub bitmap: OctantBitmap,
    pub rational_prime_count: usize,
    pub gaussian_prime_count: usize,
    pub sieve_time: Duration,
    pub generate_time: Duration,
}

fn cache_path(cache_dir: &std::path::Path, norm_bound: u64) -> PathBuf {
    cache_dir.join(format!("bitmap_norm_{norm_bound}.bin"))
}

pub fn run_pipeline(config: &PipelineConfig) -> PipelineResult {
    if let Some(cache_dir) = &config.cache_dir {
        let path = cache_path(cache_dir, config.norm_bound);
        if path.exists() {
            match fs::read(&path) {
                Ok(bytes) => match bincode::deserialize::<OctantBitmap>(&bytes) {
                    Ok(bitmap) => {
                        let gaussian_prime_count = bitmap.count();
                        return PipelineResult {
                            bitmap,
                            rational_prime_count: 0,
                            gaussian_prime_count,
                            sieve_time: Duration::ZERO,
                            generate_time: Duration::ZERO,
                        };
                    }
                    Err(err) => {
                        eprintln!("Failed to deserialize cache {}: {err}", path.display());
                    }
                },
                Err(err) => {
                    eprintln!("Failed to read cache {}: {err}", path.display());
                }
            }
        }
    }

    let sieve_start = Instant::now();
    let sieve = SegmentedSieve::new();
    let primes = sieve.sieve(config.norm_bound);
    let sieve_time = sieve_start.elapsed();

    let generate_start = Instant::now();
    let bitmap = generate_gaussian_primes(&primes, config.norm_bound);
    let generate_time = generate_start.elapsed();

    if let Some(cache_dir) = &config.cache_dir {
        let path = cache_path(cache_dir, config.norm_bound);
        if let Err(err) = fs::create_dir_all(cache_dir) {
            eprintln!(
                "Failed to create cache directory {}: {err}",
                cache_dir.display()
            );
        } else {
            match bincode::serialize(&bitmap) {
                Ok(bytes) => {
                    if let Err(err) = fs::write(&path, bytes) {
                        eprintln!("Failed to write cache {}: {err}", path.display());
                    }
                }
                Err(err) => {
                    eprintln!("Failed to serialize bitmap cache: {err}");
                }
            }
        }
    }

    PipelineResult {
        rational_prime_count: primes.len(),
        gaussian_prime_count: bitmap.count(),
        bitmap,
        sieve_time,
        generate_time,
    }
}
