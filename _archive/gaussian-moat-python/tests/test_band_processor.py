"""Tests for band-region processing in Gaussian moat connectivity."""

from __future__ import annotations

from src.band_processor import BandProcessor
from src.gaussian_gen import GaussianPrimeStream


def test_offsets_for_k_squared_2() -> None:
    bp = BandProcessor(2)
    expected = {
        (1, 0),
        (-1, 0),
        (0, 1),
        (0, -1),
        (1, 1),
        (1, -1),
        (-1, 1),
        (-1, -1),
    }
    assert set(bp.offsets) == expected
    assert len(bp.offsets) == 8


def test_offsets_for_k_squared_4() -> None:
    bp = BandProcessor(4)
    expected = {
        (1, 0),
        (-1, 0),
        (0, 1),
        (0, -1),
        (2, 0),
        (-2, 0),
        (0, 2),
        (0, -2),
        (1, 1),
        (1, -1),
        (-1, 1),
        (-1, -1),
    }
    assert set(bp.offsets) == expected
    assert len(bp.offsets) == 12


def test_simple_connectivity_for_k_squared_2() -> None:
    bp = BandProcessor(2)
    bp.add_prime(1, 1, 2)
    bp.add_prime(2, 1, 5)
    assert bp.origin_component_size() == 2


def test_evicts_primes_outside_band() -> None:
    bp = BandProcessor(2)
    first = bp.add_prime(1, 1, 2)
    second = bp.add_prime(5, 0, 25)

    assert first not in bp.primes
    assert first not in bp.uf
    assert second in bp.primes
    assert bp.band_size() == 1


def test_k_squared_1_origin_eventually_trapped() -> None:
    bp = BandProcessor(1)
    bp.add_prime(1, 1, 2)
    bp.add_prime(2, 1, 5)
    assert bp.origin_component_size() == 2
    assert not bp.is_origin_trapped()

    # After enough growth, the origin node is evicted from the band.
    bp.add_prime(3, 0, 9)
    bp.add_prime(4, 1, 17)
    assert bp.is_origin_trapped()
    assert bp.origin_component_size() == 0


def test_known_result_k_squared_2() -> None:
    bp = BandProcessor(2)
    max_origin_size = 0
    farthest: tuple[int, int, int] | None = None
    trapped = False

    for a, b, norm in GaussianPrimeStream(500):
        node_id = bp.add_prime(a, b, norm)

        if bp.origin_root_id is not None and bp.origin_root_id in bp.uf:
            if bp.uf.find(node_id) == bp.origin_root_id:
                if farthest is None or norm > farthest[2]:
                    farthest = (a, b, norm)

        max_origin_size = max(max_origin_size, bp.origin_component_size())

        if bp.is_origin_trapped():
            trapped = True
            break

    assert trapped
    assert max_origin_size == 14
    assert farthest == (11, 4, 137)
