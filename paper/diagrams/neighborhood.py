"""The 8 May 2026 scans. Optionally pass paper/evidence/search-cost/runs.csv."""
import csv
from pathlib import Path
from sys import argv
from draw import Canvas, blue, gray, ink, light, white

# Scan number, inner radius, crossing reported. The width stays 32,768.
tests = [
    (32, 72_739_496, True), (31, 72_739_560, False),
    (17, 72_739_688, False), (34, 72_740_584, False),
    (37, 72_740_648, False), (36, 72_740_712, True),
]
if len(argv) == 2:
    with Path(argv[1]).open() as file:
        rows = [t for t in csv.DictReader(file)
                if tests[0][1] <= int(t["r_inner"]) <= tests[-1][1]]
    assert all(t["date"] == "2026-05-08" and int(t["width"]) == 32_768
               and int(t["r_outer"]) - int(t["r_inner"]) == 32_768
               and t["verdict"] in ("SPANNING", "MOAT")
               and t["ingested"] == t["active"] for t in rows)
    assert tests == sorted(((int(t["row"]), int(t["r_inner"]),
                             t["verdict"] == "SPANNING") for t in rows),
                           key=lambda t: t[1])

c = Canvas("Six scans as both circles move", 1000, 324,
    "At fixed width 32,768, the six scans in order of increasing inner radius "
    "gave yes, no, no, no, no and yes. The first and last pairs each differ "
    "by 64 units. The lower line shows the 63 untested radii between scans "
    "32 and 31, at 72,739,496 and 72,739,560 respectively.")

def mark(x, y, yes):
    if yes:
        c.dot(x, y, 8, blue)
    else:
        c.box(x-7, y-7, 14, 14, white, ink, 3)

# The top rows are ordered observations, not a continuous plot.
xs = [205 + i*144 for i in range(6)]
for i in (0, 4):
    gap = tests[i+1][1] - tests[i][1]
    assert gap == 64 and tests[i][2] != tests[i+1][2]
    a, b = xs[i:i+2]
    c.path([(a, 41), (a, 32), (b, 32), (b, 41)], gray, 2)
    c.label((a+b)/2, 23, f"{gap} units", 21, 400, "middle", gray)
for y, s in [(68, "Inner radius"), (104, "Scan"), (145, "Crossing?")]:
    c.label(1, y, s, 21, 700)
c.line(0, 116, 999, 116, light, 1.6)
for x, (row, r, yes) in zip(xs, tests):
    c.label(x, 68, f"{r:,}", 22, 400, "middle")
    c.label(x, 104, row, 21, 400, "middle", gray)
    mark(x-26, 137, yes)
    c.label(x+11, 145, "Yes" if yes else "No", 23, 700, "middle", blue if yes else ink)

# Magnify the first gap. Each tick represents a single integer radius.
left, right = 68, 932
c.path([(xs[0]-36, 157), (xs[1]+36, 157), (right, 252), (left, 252),
        (xs[0]-36, 157)], "none", 0, "#eff3f6")
for start, end in [(xs[0]-36, left), (xs[1]+36, right)]:
    c.line(start, 157, end, 252, "#8798a6", 1.8)
a, b = tests[0][1], tests[1][1]
c.label(472, 220, f"{b-a-1} untested radii", 23, 700, "middle")
c.line(left, 252, right, 252, gray, 1.6)
for r in range(a+1, b):
    x = left + (r-a)*(right-left)/(b-a)
    h = 12 if (r-a) % 8 == 0 else 6
    c.line(x, 252-h, x, 252+h, gray, 2)
for x, (_, r, yes) in zip((left, right), tests[:2]):
    mark(x, 252, yes)
    c.label(x, 287, f"{r:,}", 22, 700, "middle")
    c.label(x, 316, "Yes" if yes else "No", 22, 700, "middle", blue if yes else ink)
c.save("module6-k36-neighborhood")
