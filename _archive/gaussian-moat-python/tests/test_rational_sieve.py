import numpy as np

from src.rational_sieve import SegmentedSieve, prime_stream, simple_sieve


def test_simple_sieve_primes_below_100():
    expected = np.array(
        [
            2,
            3,
            5,
            7,
            11,
            13,
            17,
            19,
            23,
            29,
            31,
            37,
            41,
            43,
            47,
            53,
            59,
            61,
            67,
            71,
            73,
            79,
            83,
            89,
            97,
        ],
        dtype=np.int64,
    )
    actual = simple_sieve(100)
    np.testing.assert_array_equal(actual, expected)


def test_simple_sieve_pi_1e6():
    assert len(simple_sieve(10**6)) == 78498


def test_segmented_matches_simple_count_1e6():
    segmented = np.concatenate(list(SegmentedSieve(10**6)))
    simple = simple_sieve(10**6)
    assert len(segmented) == len(simple)


def test_segmented_pi_1e7():
    segmented = np.concatenate(list(SegmentedSieve(10**7)))
    assert len(segmented) == 664579


def test_prime_stream_is_ordered_and_matches_sieve():
    streamed = list(prime_stream(200))
    expected = simple_sieve(200).tolist()
    assert streamed == expected


def test_first_10_primes():
    first_10 = []
    for p in prime_stream(30):
        first_10.append(p)
        if len(first_10) == 10:
            break
    assert first_10 == [2, 3, 5, 7, 11, 13, 17, 19, 23, 29]


def test_simple_sieve_edge_cases():
    np.testing.assert_array_equal(simple_sieve(2), np.array([2], dtype=np.int64))
    np.testing.assert_array_equal(simple_sieve(1), np.array([], dtype=np.int64))
