# /// script
# requires-python = ">=3.8"
# dependencies = []
# ///
"""Join the reports in Figure 19 (§3.2.5), then try the pair in §3.4.

Run with python3 -B join.py. Trial division and a graph search suffice here.
We compute the logical reports and the value of byte 212, skipping GPU
execution, record packing and the full annulus scan.
"""

from math import isqrt


INNER, SIDE, JUMP = 35, 5, 2


def prime(n):
    return n > 1 and all(n % d for d in range(2, isqrt(n) + 1))


def norm(p):
    a, b = p
    return a * a + b * b


def halo(x, y, outer):
    """Enumerate the clipped halo of the square with lower-left corner (x, y)."""
    for b in range(y - JUMP, y + SIDE + JUMP + 1):
        for a in range(x - JUMP, x + SIDE + JUMP + 1):
            n = norm((a, b))
            if 0 <= a <= b and INNER**2 <= n <= outer**2:
                is_prime = prime(n) if a else (b % 4 == 3 and prime(b))
                if is_prime:
                    yield a, b


def groups(points, order):
    """Start each connected component at its first prime in the given order."""
    unseen = set(points)
    while unseen:
        first = min(unseen, key=order)
        unseen.remove(first)
        group = {first}
        stack = [first]
        while stack:
            a, b = stack.pop()
            near = {(u, v) for u, v in unseen if (a - u)**2 + (b - v)**2 <= JUMP**2}
            unseen -= near
            group.update(near)
            stack.extend(near)
        yield group


def report(x, y, outer):
    points = set(halo(x, y, outer))
    # Along a vertical face read upwards, along a horizontal one to the right.
    # Break ties by the other coordinate, increasing on BOTH sides of a face.
    ports, boundary = {}, set()
    for face, axis, edge in [('left', 0, x), ('right', 0, x + SIDE),
                             ('bottom', 1, y), ('top', 1, y + SIDE)]:
        strip = {p for p in points if abs(p[axis] - edge) <= JUMP}
        boundary.update(strip)
        ports[face] = list(groups(strip, lambda p: (p[1 - axis], p[axis])))

    # Number retained groups by first appearance in the entire halo, row first.
    labels, marks = {}, {}
    for group in groups(points, lambda p: (p[1], p[0])):
        mark = ''
        if min(map(norm, group)) <= (INNER + JUMP)**2:
            mark += 'I'
        if max(map(norm, group)) >= (outer - JUMP)**2:
            mark += 'O'
        if mark or group & boundary:
            number = len(marks) + 1
            marks[number] = mark
            for p in group:
                labels[p] = number

    # Every prime of a port belongs to the same halo group.
    faces = {face: [labels[next(iter(port))] for port in side]
             for face, side in ports.items()}
    return faces, marks


def show(name, tile):
    _, marks = tile
    marked = [f'{name}{i}={m}' for i, m in marks.items() if m]
    byte = sum(1 << (i - 1) for i, m in marks.items() if i <= 8 and 'O' in m)
    print(f"  {name} marks  {', '.join(marked) or 'none'}    byte 212 = {byte}")


def join(first, second, face, opposite, names):
    """Match the facing lists by position. No prime coordinates enter here."""
    first_faces, first_marks = first
    second_faces, second_marks = second
    a, b = first_faces[face], second_faces[opposite]
    if len(a) != len(b):
        raise ValueError('Unequal port counts')
    print(f'  {names[0]} {face} {a}  <->  {names[1]} {opposite} {b}')

    # Each row joins two names. Merge rows sharing a name, e.g. R2.
    # Keep the tile prefix throughout. L3 and R3 are different names.
    marks = {f'{names[0]}{i}': m for i, m in first_marks.items()}
    marks.update({f'{names[1]}{i}': m for i, m in second_marks.items()})
    parts = []
    for k, (i, j) in enumerate(zip(a, b), 1):
        joined = {f'{names[0]}{i}', f'{names[1]}{j}'}
        positions = {k}
        for group, ports in parts.copy():
            if group & joined:
                parts.remove((group, ports))
                joined.update(group)
                positions.update(ports)
        parts.append((joined, positions))

    for group, ports in sorted(parts, key=lambda part: min(part[1])):
        combined = {mark for name in group for mark in marks[name]}
        result = ''.join(sorted(combined)) or 'none'
        print(f"  ports {sorted(ports)}  {' '.join(sorted(group))}    marks {result}")


if __name__ == '__main__':
    print('I marks the inner collar and O the outer. Byte 212 holds outer marks 1–8.')
    for radius in (47, 48):
        print(f'\nRadii {INNER} and {radius}. Outer collar starts at {radius - JUMP}.')
        L = report(10, 35, radius)
        R = report(15, 35, radius)
        print('Figure 19. L and R, left to right')
        show('L', L)
        show('R', R)
        join(L, R, 'right', 'left', 'LR')

        print('§3.4. B below A, where A is the same tile as R')
        B = report(15, 30, radius)
        show('B', B)
        join(B, R, 'top', 'bottom', 'BA')
    print('\nI and O together prove a crossing. A missing mark in two reports')
    print('cannot rule out a crossing elsewhere in the annulus.')
