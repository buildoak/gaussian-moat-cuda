"""Compare the full 34 letters on the two boards in §7.4, using only Python."""
from __future__ import annotations
import argparse
from collections import deque
from hashlib import sha256
import json

R, S, C = 58, 5, 2
PIN = (19, 46)
OFFSETS = [(u,v) for u in range(-C,C+1) for v in range(-C,C+1)
           if 0 < u*u + v*v <= 4]


def require(h, message):
    if not h:
        raise ValueError(message)


def norm(p):
    a, b = p
    return a*a + b*b


def row(p):
    return p[1], p[0]


def grid():
    prime = [False, False] + [True] * (R*R-1)
    for p in range(2, R+1):
        if prime[p]:
            for n in range(p*p, R*R+1, p):
                prime[n] = False
    sites, jobs = set(), set()
    for y in range(R+1):
        for x in range(y+1):
            point = (x,y)
            if not 46**2 <= norm(point) <= R**2:
                continue
            if prime[norm(point)] or (not x and y%4 == 3 and prime[y]):
                sites.add(point)
            # Closed squares. A point on a grid line belongs to both sides.
            for i in range(max(0,(x-1)//S), x//S+1):
                for j in range(max(0,(y-1)//S), y//S+1):
                    jobs.add((i,j))
    return sites, sorted(jobs)


def neighbours(p):
    x,y = p
    return ((x+u,y+v) for u,v in OFFSETS)


def path(sites):
    origin = {p: None for p in sorted(sites) if norm(p) <= 48**2}
    pending = deque(origin)
    while pending:
        p = pending.popleft()
        if norm(p) >= 56**2:
            xs = []
            while p is not None:
                xs.append(p)
                p = origin[p]
            return xs[::-1]
        for q in neighbours(p):
            if q in sites and q not in origin:
                origin[q] = p
                pending.append(q)
    return []


def roots(sites, key):
    """Each union retains the lesser point. Try offsets in just one direction."""
    links = {p:p for p in sites}

    def find(p):
        while links[p] != p:
            p = links[p]
        return p

    for p in sites:
        for q in neighbours(p):
            if q > p and q in links:
                small, large = sorted((find(p),find(q)), key=key)
                links[large] = small
    return {p: find(p) for p in sites}


def report(sites, job):
    i,j = job
    a,b = i*S,j*S
    halo = {p for p in sites if a-C <= p[0] <= a+S+C and b-C <= p[1] <= b+S+C}
    groups = roots(halo,row)
    names = sorted(set(groups.values()),key=row)
    require(len(names) <= 128, 'group capacity')
    label = {p:1+k for k,p in enumerate(names)}
    packet = bytearray(256)
    pos = 4
    # All sites in this example are in a face strip.
    touched = set()
    ports = []
    for f, (axis,base) in enumerate([(1,b),(1,b+S),(0,a),(0,a+S)]):
        strip = {p for p in halo if abs(p[axis]-base) <= C}
        face_key = (lambda p:p) if axis else row
        contacts = sorted(set(roots(strip,face_key).values()),key=face_key)
        ports.append(contacts)
        touched.update(strip)
        packet[f] = len(contacts)
        for q in contacts:
            require(pos < 196, 'slot capacity')
            packet[pos] = label[groups[q]]
            pos += 1
    require(touched == halo, 'hidden site')
    for p in halo:
        k,bit = divmod(label[groups[p]]-1,8)
        if norm(p) <= 48**2:
            packet[196+k] |= 1 << bit
        if norm(p) >= 56**2:
            packet[212+k] |= 1 << bit
    if not halo:
        packet[228] = 2
    return bytes(packet), names, ports, PIN in halo


def verify():
    sites,jobs = grid()
    require(len(sites) == 79 and len(jobs) == 34 and PIN in sites, 'geometry')
    require(set(neighbours(PIN)) & sites == {(19,44),(21,46),(20,47)}, 'neighbours')
    boards = [sites,sites-{PIN}]
    walks = [path(s) for s in boards]
    require([len(w)-1 for w in walks] == [5,6], 'shortest crossings')
    require(PIN in walks[0] and PIN not in walks[1], 'forbidden landing')
    left,right = ([report(s,t) for t in jobs] for s in boards)
    affected = [job for job,detail in zip(jobs,left) if detail[-1]]
    require(affected == [(3,8),(3,9),(4,8),(4,9)], 'affected tiles')
    for job,a,b in zip(jobs,left,right):
        require(a[:3] == b[:3], f'different letter or representative at {job}')
    data = b''.join(r[0] for r in left)
    require(len(data) == 8704, 'packet lengths')
    # Controls for the other five buttons. Compare every byte, including zeros.
    controls = []
    for pin,(distance,changed,edits) in zip(walks[0], [
            (7,3,3),(6,0,0),(None,2,13),(None,2,13),(None,2,13),(None,3,19)]):
        board = sites-{pin}
        route = path(board)
        letters = [report(board,t)[0] for t in jobs]
        diff = [[k for k,(x,y) in enumerate(zip(a[0],b)) if x!=y] for a,b in zip(left,letters)]
        require((len(route)-1 if route else None) == distance, f'walk with pin at {pin}')
        require(sum(bool(r) for r in diff) == changed and sum(map(len,diff)) == edits,
                f'letters with pin at {pin}')
        controls.append(dict(pin=pin, route=route, diff=diff, sha256=sha256(b''.join(letters)).hexdigest()))
    return dict(jobs=jobs, sites=sorted(sites,key=row), walks=walks, controls=controls,
                records=[r[0].hex() for r in left], sha256=sha256(data).hexdigest())


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--json', action='store_true')
    result = verify()
    if parser.parse_args().json:
        print(json.dumps(result, separators=(',',':')))
    else:
        print('PASS 79 and 78 sites. Shortest crossings of five and six jumps.')
        for walk in result['walks']:
            print(*walk)
        print('PASS 34 jobs. All 8,704 bytes and all least points agree.')
        print('SHA-256 of the reports in column order',result['sha256'])
