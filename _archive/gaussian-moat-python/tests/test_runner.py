"""Regression tests for published Tsuchimura moat results."""

from __future__ import annotations

import pytest

from src.runner import MoatRunner


@pytest.mark.parametrize(
    ("k_squared", "max_norm", "expected_point", "expected_distance", "expected_size"),
    [
        (1, 50_000, (2, 1), 2.236, 2),
        (2, 50_000, (11, 4), 11.705, 14),
        (4, 50_000, (42, 17), 45.310, 92),
        (8, 50_000, (84, 41), 93.472, 380),
        (10, 2_000_000, (976, 311), 1024.352, 31_221),
    ],
)
def test_tsuchimura_published_results(
    k_squared: int,
    max_norm: int,
    expected_point: tuple[int, int],
    expected_distance: float,
    expected_size: int,
) -> None:
    result = MoatRunner(k_squared, max_norm=max_norm).run()

    assert result.trapped is True
    assert result.farthest_point == expected_point
    assert result.component_size == expected_size
    assert abs(result.farthest_distance - expected_distance) < 0.01
