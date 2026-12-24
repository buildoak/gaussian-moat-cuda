"""Rebuild all four halos and save independent reports for the page builder."""
from pathlib import Path
import json
import sys

sys.path.insert(0,str(Path(__file__).resolve().parent.parent))
from letters import Z, TWIN, letter, dots, check


def field(side, z):
    x,y = corner = tuple(t-t%side for t in z)
    primes, errors, _ = dots(corner,side)
    check(errors == {z}, 'wrong extra landing')
    packet, before, _, ports = letter(primes,corner,side)
    other, after, _, new_ports = letter(primes|errors,corner,side)
    check(ports==new_ports, 'port representatives differ')
    local = sorted([(u-x,v-y) for u,v in primes],key=lambda p:(p[1],p[0]))
    return dict(side=side, corner=corner, z=(z[0]-x,z[1]-y), dots=local,
                packets=[packet.hex(),other.hex()], counts=[before,after])


if __name__=='__main__':
    print(json.dumps([field(side,z) for side in (256,24) for z in (Z,TWIN)],
                     separators=(',',':')))
