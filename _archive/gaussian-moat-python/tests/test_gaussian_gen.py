import math

from src.gaussian_gen import GaussianPrimeStream


def test_first_few_gaussian_primes_in_norm_order() -> None:
    expected = [
        (1, 1, 2),
        (2, 1, 5),
        (3, 0, 9),
        (3, 2, 13),
        (4, 1, 17),
        (5, 2, 29),
        (6, 1, 37),
        (5, 4, 41),
        (7, 0, 49),
        (7, 2, 53),
        (6, 5, 61),
    ]
    actual = list(GaussianPrimeStream(61))
    assert actual == expected


def test_total_count_norm_le_100() -> None:
    primes = list(GaussianPrimeStream(100))
    assert len(primes) == 14


def test_all_points_in_first_octant() -> None:
    for a, b, _ in GaussianPrimeStream(10_000):
        assert 0 <= b <= a


def test_norms_are_non_decreasing() -> None:
    norms = [norm for _, _, norm in GaussianPrimeStream(100_000)]
    assert norms == sorted(norms)


def test_norm_matches_coordinates() -> None:
    for a, b, norm in GaussianPrimeStream(100_000):
        assert a * a + b * b == norm


def test_count_norm_le_1e6_and_asymptotic_scale() -> None:
    count = sum(1 for _ in GaussianPrimeStream(10**6))
    assert count == 39_263

    x = 1_000.0
    estimate = x * x / (4.0 * math.log(x))
    relative_error = abs(count - estimate) / estimate
    assert relative_error < 0.12
