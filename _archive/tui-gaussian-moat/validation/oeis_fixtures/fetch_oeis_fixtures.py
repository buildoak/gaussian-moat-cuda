#!/usr/bin/env python3
"""Fetch OEIS b-files and build Gaussian-prime validation fixtures."""

from __future__ import annotations

import json
import math
import urllib.request
from typing import Dict, List

BASE_URL = "https://oeis.org/{id}/b{digits}.txt"
SEQUENCES: Dict[str, str] = {
    "A002145": "Primes of the form 4n + 3",
    "A002496": "Primes of the form n^2 + 1",
    "A055025": "Norms of Gaussian primes in the first quadrant",
    "A091100": "Number of Gaussian primes with norm <= n",
}



def fetch_bfile(sequence_id: str) -> List[int]:
    digits = sequence_id[1:]
    url = BASE_URL.format(id=sequence_id, digits=digits)
    request = urllib.request.Request(
        url,
        headers={
            "User-Agent": (
                "Mozilla/5.0 (X11; Linux x86_64) "
                "AppleWebKit/537.36 (KHTML, like Gecko) "
                "Chrome/124.0.0.0 Safari/537.36"
            )
        },
    )
    with urllib.request.urlopen(request, timeout=30) as response:
        data = response.read().decode("utf-8", errors="ignore")

    values: List[int] = []
    for line in data.splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        parts = line.split()
        if len(parts) < 2:
            continue
        try:
            value = int(parts[1])
        except ValueError:
            continue
        values.append(value)
    return values



def prime_sieve(limit: int) -> List[int]:
    if limit < 2:
        return []
    is_prime = [True] * (limit + 1)
    is_prime[0] = is_prime[1] = False
    for n in range(2, int(math.isqrt(limit)) + 1):
        if is_prime[n]:
            step = n
            start = n * n
            is_prime[start : limit + 1 : step] = [False] * (((limit - start) // step) + 1)
    return [n for n, is_p in enumerate(is_prime) if is_p]



def gaussian_representation_of_prime(p: int) -> Dict[str, int]:
    limit = int(math.isqrt(p))
    for a in range(1, limit + 1):
        b2 = p - a * a
        if b2 <= 0:
            break
        b = int(math.isqrt(b2))
        if b * b == b2:
            return {"a": a, "b": b}
    raise ValueError(f"No Gaussian representation found for prime {p}")



def main() -> None:
    all_fetched = {}
    for sequence_id, name in SEQUENCES.items():
        values = fetch_bfile(sequence_id)
        all_fetched[sequence_id] = {
            "sequence_id": sequence_id,
            "name": name,
            "values": values,
            "count": len(values),
        }

    # write the three requested fixture files
    for sequence_id in ("A002145", "A002496", "A055025"):
        payload = all_fetched[sequence_id]
        with open(f"validation/oeis_fixtures/{sequence_id}.json", "w", encoding="utf-8") as handle:
            json.dump(payload, handle, indent=2)

    # combined test vectors
    mod4_three_primes = [v for v in all_fetched["A002145"]["values"] if v <= 10000]
    prime_list = prime_sieve(10000)
    mod4_one_primes = [p for p in prime_list if p % 4 == 1 and p <= 10000 and p > 1]

    factorizations = []
    for p in mod4_one_primes:
        rep = gaussian_representation_of_prime(p)
        factorizations.append(
            {
                "prime": p,
                "a": rep["a"],
                "b": rep["b"],
                "gaussian_prime": f"{rep['a']}+{rep['b']}i",
                "gaussian_conjugate": f"{rep['a']}-{rep['b']}i",
                "norm": p,
            }
        )

    combined = {
        "mod4_three_primes_up_to_10000": mod4_three_primes,
        "mod4_one_primes_up_to_10000": mod4_one_primes,
        "gaussian_prime_factorizations": factorizations,
        "counts": {
            "mod4_three_primes": len(mod4_three_primes),
            "mod4_one_primes": len(mod4_one_primes),
            "gaussian_factorizations": len(factorizations),
        },
    }

    with open("validation/oeis_fixtures/combined_test_vectors.json", "w", encoding="utf-8") as handle:
        json.dump(combined, handle, indent=2)

    print("OEIS fetch complete")
    for key, payload in all_fetched.items():
        print(f"{key}: {payload['count']}")


if __name__ == "__main__":
    main()
