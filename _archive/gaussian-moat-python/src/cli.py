"""CLI entrypoint for Gaussian moat solving."""

from __future__ import annotations

import argparse

from .runner import MoatRunner


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Gaussian Moat Solver (Tsuchimura 2004)"
    )
    parser.add_argument(
        "--k-squared",
        type=int,
        required=True,
        help="Square of step size (e.g., 20 for k=sqrt(20))",
    )
    parser.add_argument(
        "--max-norm",
        type=float,
        default=None,
        help="Maximum norm to sieve up to (default: auto)",
    )
    parser.add_argument(
        "--verbose",
        "-v",
        action="store_true",
        help="Print progress every 1M primes",
    )
    args = parser.parse_args()

    max_norm = int(args.max_norm) if args.max_norm else None
    runner = MoatRunner(args.k_squared, max_norm=max_norm, verbose=args.verbose)
    result = runner.run()
    print(result)


if __name__ == "__main__":
    main()
