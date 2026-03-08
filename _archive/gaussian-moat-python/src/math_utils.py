"""Integer and modular arithmetic helpers for Gaussian moat computations."""

from __future__ import annotations


_MR_WITNESSES = (2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37)


def isqrt(n: int) -> int:
    """Return floor(sqrt(n)) using Newton's method."""
    if n < 0:
        raise ValueError("isqrt() argument must be nonnegative")
    if n < 2:
        return n

    x = 1 << ((n.bit_length() + 1) // 2)
    while True:
        y = (x + n // x) // 2
        if y >= x:
            return x
        x = y


def is_prime(n: int) -> bool:
    """Deterministic Miller-Rabin for n < 3.3e24 using fixed witnesses."""
    if n < 2:
        return False
    if n in _MR_WITNESSES:
        return True
    if n % 2 == 0:
        return False

    for p in _MR_WITNESSES[1:]:
        if n % p == 0:
            return False

    d = n - 1
    s = 0
    while d % 2 == 0:
        d //= 2
        s += 1

    for a in _MR_WITNESSES:
        if a % n == 0:
            continue
        x = pow(a, d, n)
        if x == 1 or x == n - 1:
            continue
        for _ in range(s - 1):
            x = pow(x, 2, n)
            if x == n - 1:
                break
        else:
            return False
    return True


def tonelli_shanks(n: int, p: int) -> int:
    """Find x with x^2 = n (mod p), where p is an odd prime and n is a QR mod p."""
    if p <= 2 or p % 2 == 0:
        raise ValueError("p must be an odd prime")

    n %= p
    if n == 0:
        return 0
    if pow(n, (p - 1) // 2, p) != 1:
        raise ValueError("n is not a quadratic residue modulo p")
    if p % 4 == 3:
        return pow(n, (p + 1) // 4, p)

    q = p - 1
    s = 0
    while q % 2 == 0:
        q //= 2
        s += 1

    z = 2
    while pow(z, (p - 1) // 2, p) != p - 1:
        z += 1

    m = s
    c = pow(z, q, p)
    t = pow(n, q, p)
    r = pow(n, (q + 1) // 2, p)

    while t != 1:
        i = 0
        t2 = t
        while t2 != 1:
            t2 = pow(t2, 2, p)
            i += 1
            if i == m:
                raise ValueError("tonelli-shanks failed to converge")

        b = pow(c, 1 << (m - i - 1), p)
        r = (r * b) % p
        t = (t * b * b) % p
        c = (b * b) % p
        m = i

    return r


def cornacchia(p: int) -> tuple[int, int]:
    """For prime p == 1 (mod 4), return (a, b) with a^2 + b^2 = p and a > b > 0."""
    if p <= 2 or p % 4 != 1:
        raise ValueError("p must be a prime congruent to 1 mod 4")

    x = tonelli_shanks(p - 1, p)
    if x <= p // 2:
        x = p - x

    p_copy = p
    root_p = isqrt(p)
    while x > root_p:
        x, p_copy = p_copy % x, x

    a = x
    b2 = p - a * a
    b = isqrt(b2)
    if b * b != b2:
        raise ValueError("cornacchia failed to find representation")

    a, b = max(a, b), min(a, b)
    if b <= 0 or a <= b or a * a + b * b != p:
        raise ValueError("invalid representation from cornacchia")
    return a, b
