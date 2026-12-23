# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""How little can we send if the only question is crossing? See §§4.8 and E.5.

This reference implementation uses Python integers. It accepts the fields
of a valid report, or a failure. It does not establish that a report is
correct. Check the address, geometry, execution and status separately.
"""
from __future__ import annotations

from bisect import bisect_right
from functools import cache
from itertools import accumulate
from math import comb
from typing import NamedTuple, Sequence

LIMIT = 192
SIZE = 113


def require(ok, msg):
    if not ok:
        raise ValueError(msg)


@cache
def ways(n: int, b: int) -> int:
    """How many ways can we place n more contacts after seeing b classes?"""
    if n == 0:
        return 1
    return b * ways(n-1, b) + ways(n-1, b+1)


def messages(n):
    return ways(n, 2) + 1


def layouts(n, faces=4):
    return comb(n+faces-1, faces-1)


# Code 0 represents failure. START[n] is the first code for n ports.
START = list(accumulate((layouts(n)*messages(n) for n in range(LIMIT+1)), initial=1))


def number(xs: Sequence[int]) -> int:
    """Lexicographic rank of a string of class numbers, from zero."""
    b, rank = 2, 0
    for i,x in enumerate(xs):
        require(type(x) is int and 0 <= x <= b, "out of order")
        rank += x * ways(len(xs)-1-i, b)
        if x == b:
            b += 1
    return rank


def recover(n: int, rank: int) -> tuple[int,...] | None:
    """None in this field means that the two terminals are already joined."""
    require(type(n) is int and 0 <= n <= LIMIT, "port count")
    require(type(rank) is int and 0 <= rank <= ways(n,2), "partition number")
    if rank == ways(n,2):
        return None
    out, b = [], 2
    for left in reversed(range(n)):
        block = ways(left,b)
        if rank < b*block:
            x,rank = divmod(rank,block)
            out.append(x)
        else:
            rank -= b*block
            out.append(b)
            b += 1
    require(rank == 0, "partition remainder")
    return tuple(out)


def shape(s):
    """Count the length tuples preceding s at this same total."""
    n, index = sum(s), 0
    for i,x in enumerate(s[:-1]):
        # All tuples less the tuples whose first length is at least x.
        index += layouts(n,4-i) - layouts(n-x,4-i)
        n -= x
    return index


def lengths(n, index):
    require(0 <= index < layouts(n), "tuple number")
    out = []
    for other in (3,2,1):
        for x in range(n+1):
            block = layouts(n-x,other)
            if index < block:
                out.append(x)
                n -= x
                break
            index -= block
    require(index == 0, "tuple remainder")
    return tuple(out+[n])


class Letter(NamedTuple):
    sizes: tuple[int, ...]
    names: tuple[int, ...] | None


def encode(report: Letter | None) -> bytes:
    """Failure uses the all-zero string. Joined terminals still need the lengths."""
    if report is None:
        return bytes(SIZE)
    s, xs = report
    require(len(s)==4 and all(type(i) is int and i>=0 for i in s), "four lengths")
    n = sum(s)
    require(n<=LIMIT and (xs is None or len(xs)==n), "wrong number of contacts")
    state = ways(n,2) if xs is None else number(xs)
    code = START[n] + shape(s)*messages(n) + state
    return code.to_bytes(SIZE,'big')


def decode(data: bytes) -> Letter | None:
    require(len(data)==SIZE, "wrong message size")
    k = int.from_bytes(data,'big')
    if not k:
        return None
    require(k < START[-1], "unassigned message")
    n = bisect_right(START,k)-1
    layout, state = divmod(k-START[n],messages(n))
    return Letter(lengths(n,layout),recover(n,state))


def canonical(groups: Sequence[int], inner=0, outer=0):
    """Name 0 is the inner class, 1 the outer class. New ones start at 2."""
    if inner & outer:
        return None
    used = {}
    xs = []
    for x in groups:
        flag = 1 << (x-1)
        if inner & flag:
            xs.append(0)
        elif outer & flag:
            xs.append(1)
        else:
            xs.append(used.setdefault(x, len(used)+2))
    return tuple(xs)


def from_bytes(wire: bytes) -> Letter | None:
    """Extract the question that the 256 bytes answer. A failure is never a yes."""
    require(len(wire)==256, "expected a 256-byte input")
    if wire[228] & 1:
        return None
    require(wire[228] in (0,2) and not any(wire[229:]), "reserved status or padding")
    s = tuple(wire[:4])
    n = sum(s)
    require(n <= LIMIT and not any(wire[4+n:196]), "port count or padding")
    groups = wire[4:4+n]
    require(all(1 <= x <= 128 for x in groups), "group label")
    require(wire[228]!=2 or not any(wire[:228]), "nonempty empty tile")
    xs = canonical(groups, int.from_bytes(wire[196:212],'little'),
                   int.from_bytes(wire[212:228],'little'))
    return Letter(s,xs)


def compact(wire: bytes) -> bytes:
    return encode(from_bytes(wire))
