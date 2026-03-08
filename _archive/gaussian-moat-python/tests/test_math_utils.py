from src.math_utils import cornacchia, is_prime, isqrt, tonelli_shanks


def test_isqrt_values() -> None:
    assert isqrt(0) == 0
    assert isqrt(1) == 1
    assert isqrt(4) == 2
    assert isqrt(8) == 2
    assert isqrt(9) == 3
    assert isqrt(10**18) == 10**9


def test_is_prime_small_primes() -> None:
    for n in (2, 3, 5, 7, 11, 13):
        assert is_prime(n)


def test_is_prime_small_composites() -> None:
    for n in (0, 1, 4, 6, 8, 9, 10):
        assert not is_prime(n)


def test_is_prime_large_prime() -> None:
    assert is_prime(999_999_937)


def test_tonelli_shanks_known_cases() -> None:
    cases = [
        (10, 13),
        (5, 41),
        (56, 101),
    ]
    for n, p in cases:
        x = tonelli_shanks(n, p)
        assert (x * x) % p == n % p


def test_cornacchia_known_representations() -> None:
    expected = {
        5: (2, 1),
        13: (3, 2),
        17: (4, 1),
        29: (5, 2),
        37: (6, 1),
        41: (5, 4),
        53: (7, 2),
        89: (8, 5),
        97: (9, 4),
    }
    for p, pair in expected.items():
        a, b = cornacchia(p)
        assert (a, b) == pair
        assert a * a + b * b == p
        assert a > b > 0
