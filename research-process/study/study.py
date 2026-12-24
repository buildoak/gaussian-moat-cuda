"""Reconcile the daily account, group it by Monday and draw both calendars."""
import argparse
import csv
import io
from collections import Counter
from datetime import date, timedelta
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
DAY = timedelta(days=1)
FIRST, LAST = date(2026, 2, 26), date(2026, 12, 22)


def read(name, delimiter=","):
    with (HERE / name).open(encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f, delimiter=delimiter, strict=True))


def monday(day):
    return day - day.weekday() * DAY


def reconcile(days):
    total = sum(days.values(), Counter())
    usage = ROOT / "paper/evidence/usage"
    first = read(usage / "through-20-december.tsv", "\t")[-1]
    last = read(usage / "final-days.tsv", "\t")
    for field, old, new in (("new_leads", "author", "new_main"),
                            ("new_workers", "workers", "new_workers"),
                            ("input", "input", "input"), ("output", "output", "output"),
                            ("cache_reads", "cache_reads", "cache_reads")):
        assert total[field] == int(first[old]) + sum(int(r[new]) for r in last), field
    assert total["new_other"] == int(first["warmups"]) + int(first["unassigned"])
    assert sum(total["new_" + k] for k in ("leads", "workers", "other")) == 3190
    durations = read("durations.csv")
    for row in durations:
        assert int(row["workers"]) == sum(int(row[k]) for k in
                                          ("timed", "paired", "through_last_usage", "log_span"))
        assert int(row["workers"]) == sum(int(row[k]) for k in
                                          ("native", "matched_launch", "older_launch"))
    for k in ("workers", "elapsed_ms", "over_hour", "long_worker_ms"):
        assert sum(int(r[k]) for r in durations[:-1]) == int(durations[-1][k])
    assert int(durations[-1]["workers"]) == int(first["workers"])
    print(f"3,190 sessions on {sum(bool(r['input'] + r['output']) for r in days.values())} UTC dates")
    print(f"{total['input']:,} input including {total['cache_reads']:,} reads, {total['output']:,} output")


def calendar(days):
    out = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 956 524" role="img" aria-labelledby="title desc">',
           '<title id="title">Two views of the Gaussian Moat project in 2026</title>',
           '<desc id="desc">Each column runs from Monday to Sunday. Worker starts peak on 22 December. Output peaks on 17 December. The square outlined in black marks 16 May.</desc>',
           '<rect width="956" height="524" rx="14" fill="#fbfbf7"/>',
           '<g font-family="Helvetica, Arial, sans-serif" fill="#19302d">']

    def text(x, y, label, size=13, weight=400):
        out.append(f'<text x="{x}" y="{y}" font-size="{size}" font-weight="{weight}">{label}</text>')

    for y, key, title, limits, labels, palette in [
        (0, "new_workers", "Worker sessions first seen", [1, 6, 21, 51],
         ["0", "1–5", "6–20", "21–50", "51+"],
         ["e6eae6", "b2edbc", "5eca85", "19965a", "065238"]),
        (235, "output", "Output tokens across all roles", [1, 50001, 250001, 1000001],
         ["0", "1–50k", "to 250k", "to 1M", "over 1M"],
         ["e6eae6", "bde1fb", "74baee", "327acd", "163c79"]),
    ]:
        text(24, y + 34, title, 21, 700)
        for i, entry in enumerate(labels):
            x = 472 + 94 * i
            out.append(f'<rect x="{x}" y="{y+20}" width="15" height="15" rx="3" fill="#{palette[i]}"/>')
            text(x + 20, y + 33, entry)
        for i, label in enumerate(["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]):
            text(25, y + 90 + 20 * i, label)
        for d, row in days.items():
            x = 64 + 20 * ((d - monday(FIRST)).days // 7)
            if d.day == 1:
                text(x, y + 64, "Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec".split()[d.month-1], 14, 600)
            color = palette[sum(row[key] >= n for n in limits)]
            style = ' stroke="#151f20" stroke-width="2.5"' if d == date(2026, 5, 16) else ""
            out.append(f'<rect x="{x}" y="{y+77+20*d.weekday()}" width="17" height="17" '
                       f'rx="3" fill="#{color}"{style}><title>{d} · {title} · {row[key]:,}</title></rect>')
    text(24, 493, "16 May", 15, 700)
    text(86, 493, "·  √40 scan recorded   /   0 new workers   /   34,570 output tokens", 15)
    text(735, 493, "26 Feb – 22 Dec 2026 UTC", 14)
    return "\n".join(out + ["</g>", "</svg>", ""])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true", help="regenerate weeks.csv and calendar.svg")
    parser.add_argument("--week", type=date.fromisoformat, help="inspect the week containing YYYY-MM-DD")
    args = parser.parse_args()
    if not __debug__:
        parser.error("Enable Python assertions.")
    if args.week and not FIRST <= args.week <= LAST:
        parser.error("Date outside the account.")
    days, weeks = {}, {}
    for row in read("days.csv"):
        d = date.fromisoformat(row.pop("date"))
        assert d == FIRST + len(days) * DAY
        r = days[d] = Counter({k: int(v) for k, v in row.items()})
        assert min(r.values()) >= 0 and r["cache_reads"] <= r["input"]
        for k in ("input", "output"):
            assert sum(r[role + "_" + k] for role in ("lead", "worker", "other")) == r[k]
        for role, plural in (("lead", "leads"), ("worker", "workers"), ("other", "other")):
            assert r["new_" + plural] <= r[role + "_days"]
        w = weeks.setdefault(monday(d), Counter())
        w.update(r)
        w["days_covered"] += 1
        w["days_with_usage"] += bool(r["input"] + r["output"])
        w["new_sessions"] += r["new_leads"] + r["new_workers"] + r["new_other"]
        w["input_less_reads"] += r["input"] - r["cache_reads"]
    assert d == LAST and len(weeks) == 44
    reconcile(days)
    cases = read("cases.csv")
    assert len({c["id"] for c in cases}) == len(cases)
    for c in cases:
        assert all(c.values()) and None not in c
        path = (ROOT / c["path"]).resolve()
        assert path.is_relative_to(ROOT) and path.is_file()
        weeks[monday(date.fromisoformat(c["date"]))]["selected_cases"] += 1
    fields = ["days_covered", "days_with_usage", "new_sessions", "new_leads", "new_workers",
              "new_other", "input", "cache_reads", "input_less_reads", "output",
              "lead_days", "worker_days", "other_days", "lead_input", "worker_input",
              "other_input", "lead_output", "worker_output", "other_output", "selected_cases"]
    table = io.StringIO()
    writer = csv.writer(table, lineterminator="\n")
    writer.writerow(["monday"] + fields)
    for d, row in weeks.items():
        writer.writerow([d] + [row[k] for k in fields])
    for name, text in (("weeks.csv", table.getvalue()), ("calendar.svg", calendar(days))):
        if args.write:
            (HERE / name).write_bytes(text.encode())
        elif (HERE / name).read_bytes() != text.encode():
            raise SystemExit(f"{name} disagrees with the input tables")
    print(f"{len(weeks)} weeks, {len(cases)} selected cases, two calendars")
    if args.week:
        start = monday(args.week)
        print("UTC date      leads+   workers+    input     cache reads   output")
        for d, r in days.items():
            if monday(d) == start:
                print(d, *(f"{r[k]:>10,}" for k in ("new_leads", "new_workers", "input", "cache_reads", "output")))
        print("Week of", start, dict(weeks[start]))
        for c in cases:
            if monday(date.fromisoformat(c["date"])) == start:
                print(c["date"], c["question"], c["path"])


if __name__ == "__main__":
    main()
