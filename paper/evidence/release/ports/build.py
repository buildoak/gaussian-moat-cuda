#!/usr/bin/env python3
"""Regenerate the two illustrations and the offline port experiment."""
from html import escape
from pathlib import Path
import sys

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
import repeats  # noqa: E402

INK, TEAL, INDIGO, RUST = "#153540", "#006c5d", "#234f99", "#ab3518"
GREY = "#536d75"
WHITE = "#fff"


def txt(x, y, text, size=19, color=INK, weight=500, anchor="middle"):
    return (f'<text x="{x}" y="{y}" font-size="{size}" fill="{color}" '
            f'font-weight="{weight}" text-anchor="{anchor}">{escape(str(text))}</text>')


def box(x, y, w, h, fill, r=0, stroke="none", width=1.5):
    return (f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" '
            f'fill="{fill}" stroke="{stroke}" stroke-width="{width}"/>')


def line(points, stroke, width=2, dash=""):
    path = " ".join(f"{x},{y}" for x, y in points)
    dashed = f' stroke-dasharray="{dash}"' if dash else ""
    return (f'<polyline points="{path}" stroke="{stroke}" stroke-width="{width}" '
            f'fill="none"{dashed}/>')


def point(x, y, r, color, stroke="none", width=2):
    return (f'<circle cx="{x}" cy="{y}" r="{r}" fill="{color}" '
            f'stroke="{stroke}" stroke-width="{width}"/>')


def svg(w, h, title, desc, content):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" '
            f'width="{w}" height="{h}" role="img" aria-label="{escape(title)}">'
            f'<title>{escape(title)}</title><desc>{escape(desc)}</desc>'
            '<g font-family="Arial, Helvetica, sans-serif" stroke-linecap="round" stroke-linejoin="round">'
            + "\n".join(content) + "</g></svg>")


def slips(data, short):
    a, b = data["top"], data["low"]
    count = 5 if short else 6
    rows = []
    for row in (a, b):
        rows.append([(i+1, g) for i, g in enumerate(row[:6])
                     if not short or row.index(g) == i])
    assert all(len(t) == count for t in rows)
    left = 163 if short else 129
    def sx(i):
        return left + 66*i
    out = [box(0, 0, 516, 195, WHITE)]
    out.extend([txt(4, 24, "Port", 17, GREY, 500, "start"),
                txt(4, 73, "Above", 19, INK, 600, "start"),
                txt(4, 137, "Below", 19, INK, 600, "start"),
                txt(4, 180, "Port", 17, GREY, 500, "start")])
    # Both programs match by position, even if the old port IDs disagree.
    for i in range(count):
        wrong = rows[0][i][0] != rows[1][i][0]
        on_route = rows[0][i][0] in (3, 6)
        color = RUST if wrong else TEAL if on_route else "#a6b5b9"
        out.append(line([(sx(i), 84), (sx(i), 110)], color, 3.8 if wrong or on_route else 2, "4 5" if wrong else ""))
        if wrong:
            for sign in (-1, 1):
                out.append(line([(sx(i)-6, 97-6*sign), (sx(i)+6, 97+6*sign)], color, 3))
        for j, y in enumerate((65, 129)):
            port, g = rows[j][i]
            strong = port in (3, 6)
            related = port in (4,5)
            ink = TEAL if strong else INDIGO if related else INK
            fill = "#e4f2ee" if strong else "#edf3fb" if related else "#f3f6f6"
            out.append(box(sx(i)-25, y-21, 50, 42, fill, 6, RUST if wrong else ink, 2.4 if wrong else 1.4))
            out.append(txt(sx(i), y+8, g, 25, ink, 650))
            out.append(txt(sx(i), 24 if j == 0 else 180, port, 19, RUST if wrong else GREY, 700 if wrong else 500))
    return out


def plot(data, short):
    out = []
    def screen(pt):
        return 258 + 14*(pt[0]-33), 176 - 14*pt[1]
    top = screen((0, 6))[1]
    height = 6*14
    out += [box(0, 0, 516, 423, WHITE),
            box(9, 15, 498, top-15, "#fffbf3", 4),
            box(9, top, 498, 2*height, "#edf3f4"),
            box(9, top+2*height, 498, 145, "#f4fbf8", 4),
            line([(9, top), (507, top)], "#acbfc2", 1.5),
            line([(9, top+height), (507, top+height)], "#95aaae", 1.7, "5 6"),
            line([(9, top+2*height), (507, top+2*height)], "#acbfc2", 1.5)]
    p, q, r = [data["ports"][i] for i in (2, 4, 5)]
    pts = data["points"]
    assert (p,q,r) == ((24,-3),(40,5),(41,-2))
    assert pts[p] == pts[r] != pts[q]
    route = data["route"]
    assert route[0] == p and route[-1] == r
    out += [line(list(map(screen, route)), TEAL, 3.8, "4 6" if short else "")]
    if short:
        out.append(line([screen(q),screen(r)], RUST, 3.8, "7 6"))
        x, y = screen((40.5, 1.5))
        out.append(point(x, y, 12, WHITE))
        for sign in (-1,1):
            out.append(line([(x-7, y-sign*7), (x+7, y+sign*7)], RUST, 4))
    for pos, group in sorted(pts.items()):
        x, y = screen(pos)
        if pos in (p, q, r):
            color = INDIGO if pos == q else TEAL
            out += [point(x, y, 9, WHITE, color, 3.1), point(x, y, 4.5, color)]
        elif pos in route:
            out += [point(x, y, 5.5, TEAL, WHITE, 1.7)]
        elif group == pts[q]:
            out.append(box(x-3.8, y-3.8, 7.6, 7.6, INDIGO, 1))
        else:
            out.append(point(x, y, 3.5, "#85a0a0"))
    for pos, n, dx, dy in [(p,3,-12,-27),(q,5,16,-28),(r,6,34,-12)]:
        color = INDIGO if pos == q else TEAL
        x, y = screen(pos)
        out += [line([(x+0.34*dx,y+0.34*dy),(x+dx,y+dy)],color,1.4),
                box(x+dx-19, y+dy-13, 38, 26, WHITE, 4),
                txt(x+dx,y+dy+6,"P"+str(n),18,color,700)]
    out += [box(16, 123, 121, 30, "#edf3f4", 3),
            txt(22, 144, "Shared strip", 18, GREY, 500, "start"),
            txt(21, 380, "Lower tile", 18, GREY, 500, "start"),
            line([(24, 287), (108, 287)], INK, 1.8),
            line([(24, 282), (24, 292)], INK, 1.8),
            line([(108, 282), (108, 292)], INK, 1.8),
            txt(66, 315, "6 units", 17, INK)]
    return out


def main():
    data = repeats.main(HERE.parent / "measurements")
    versions=[]
    for short in (False,True):
        title = ("Cutting the lists to 16 entries invents a connection" if short else
                 "An eight-jump detour through the lower halo")
        desc = ("Fifth position. Port 6 on top has been matched to port 5 below it. The two groups are disconnected."
                if short else "The two nines in the lower report connect ports 3 and 6. The green route leaves the common strip.")
        versions.append((title,desc,slips(data, short),plot(data, short)))
    cards=[]
    still = [box(0,0,1056,702,WHITE),line([(528,12),(528,691)],"#c9d5d7",1.5)]
    for i,(title,desc,slip,chart) in enumerate(versions):
        label = ("Keep all 22 positions", "Keep only the first of each label")[i]
        cards.append((svg(516,195,label,desc,slip),svg(516,423,title,desc,chart)))
        x=i*540
        still += [txt(x+258,33,label,24,INK,700), f'<g transform="translate({x} 47)">',
                  *slip, '<g transform="translate(0 198)">',*chart,'</g></g>',
                  txt(x+258,684,("The two 9s join ports 3 and 6.","Port 6 is now paired with port 5.")[i],
                      22,(TEAL,RUST)[i],700)]
    (HERE/"comparison.svg").write_text(svg(1056,702,"One fence, two ways to report it",
           "Left, the matching positions. Right, the wrong fifth pair. Only the beginning of each list is shown.",still)+"\n")
    html = (HERE/"page.in").read_text()
    for idx, mode in enumerate(("FULL", "SHORT")):
        for name,value in zip(("SLIPS","CHART"),cards[idx],strict=True):
            token="@@"+mode+"_"+name+"@@"
            assert html.count(token)==1
            html=html.replace(token,value)
    for name in ["top","low"]:
        html=html.replace("@@"+name.upper()+"@@"," ".join(map(str,data[name])))
    assert "@@" not in html
    (HERE/"index.html").write_text(html)

if __name__ == "__main__":
    main()
