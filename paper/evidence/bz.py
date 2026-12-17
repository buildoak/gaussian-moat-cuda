"""Exact boundary-interval arithmetic for the annuli in the paper.

Write A = inner², B = outer² and q(x) = floor(sqrt(4 K x)).
Expanding the two intervals from Appendix E and taking floor/ceiling gives

  BZ_I    A+K+q(A-1) ... A+K+q(A)
  BZ_O    B+K-q(B)   ... B+K-q(B+1).

Both of these *integer* ranges include their endpoints. For example the open
left end of BZ_I is A-1+K+sqrt(4 K (A-1)). The first admissible integer is
its floor plus one. For BZ_O use ceil(N-x) = N-floor(x) for integer N.
"""

import argparse
import json
from math import isqrt


def intervals(k, inner, outer):
    if k < 1 or not 0 < inner < outer or inner**2 < k:
        raise ValueError("expected K > 0 and sqrt(K) <= inner < outer")
    a, b = inner**2, outer**2

    def q(x):
        return isqrt(4 * k * x)

    return {
        "BZ_I": list(range(a + k + q(a - 1), a + k + q(a) + 1)),
        "BZ_O": list(range(b + k - q(b), b + k - q(b + 1) + 1)),
    }


def exclusion(n):
    """Exhibit an elementary reason a candidate cannot be a Gaussian-prime norm.

    Only small factors are needed for the paper's inputs. Fail closed on any
    unresolved candidate instead of silently treating it as composite.
    """
    if n == 2:
        raise ValueError("2 is the norm of 1+i")
    if n % 4 != 1:
        return f"{n % 4} modulo 4 and distinct from 2"
    root = isqrt(n)
    if root * root == n and root > 1:
        if root % 4 != 3:
            return f"square of {root}, whose residue modulo 4 is {root % 4}"
        value = root
    else:
        value = n
    for divisor in range(3, min(isqrt(value), 10_000) + 1, 2):
        if value % divisor == 0:
            return f"{divisor} divides {value} (proper divisor)"
    raise ValueError(f"unresolved norm {n}, inspect separately")


def check(k, inner, outer):
    return {zone: [{"norm": n, "excluded_by": exclusion(n)} for n in candidates]
            for zone, candidates in intervals(k, inner, outer).items()}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Check the two boundary intervals using integers.")
    parser.add_argument("k_sq", type=int)
    parser.add_argument("inner", type=int)
    parser.add_argument("outer", type=int)
    args = parser.parse_args()
    print(json.dumps(check(args.k_sq, args.inner, args.outer), indent=2))
