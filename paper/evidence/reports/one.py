"""Check the one-unit change in both K = 40 circles using integers."""
import json
import sys

from occupancy import prime, repository


def shifts(evidence):
    sys.path.insert(0, str(evidence))
    from bz import intervals

    x, y = 494469694, 697513249
    n = x*x + y*y
    assert n == 731025010814989637 and prime(n)
    for i, r in enumerate((855000000, 855000001)):
        q = intervals(40, r, r + 262144)
        if i == 0:
            assert q == dict(BZ_I=[n], BZ_O=[731473324141171290])
        else:
            assert q == dict(BZ_I=[731025012524989651], BZ_O=[731473325851695567])
            assert all(z % 4 == 3 for v in q.values() for z in v)
        assert 0 <= n - r*r - 40 and (n - r*r - 40)**2 <= 160*r*r
        # Include the zero displacement.
        gap = {(a, b): (x+a)**2 + (y+b)**2 - r*r
               for a in range(-6, 7) for b in range(-6, 7) if a*a + b*b <= 40}
        assert len(gap) == 129 and min(gap, key=gap.get) == (-2, -6)
        assert min(gap.values()) == 466951913 - i*1710000001
        landing = [v for v in gap if gap[v] < 0]
        assert landing == [[], [(-5,-3), (-4,-4), (-3,-5), (-2,-6), (-1,-6)]][i]
        assert all(not prime(gap[v] + r*r) for v in landing)
        yield dict(R=r, intervals=q, inside_displacements=landing,
                   prime_inside_displacements=[], min_gap=min(gap.values()))


if __name__ == '__main__':
    for record in shifts(repository() / 'paper/evidence'):
        print(json.dumps(record))
