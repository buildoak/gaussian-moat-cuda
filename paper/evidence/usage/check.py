"""Check the arithmetic of the aggregate session table in the manuscript."""
import csv
from pathlib import Path
from collections import Counter

if not __debug__:
    raise RuntimeError("Run with assertions enabled.")
root=Path(__file__).resolve().parent
def rows(file):
    with (root/file).open(encoding="utf-8") as f:
        return list(csv.DictReader(f,delimiter='\t'))
def integer_row(row):
    return Counter({k:int(v) for k,v in row.items() if v.isdigit()})
def check(r):
    assert r["sessions"]==r["author"]+r["workers"]+r["warmups"]+r["unassigned"]
    assert r["input"]>=r["cache_reads"]>0 and r["output"]>0
    assert r["total"]==r["input"]+r["output"]
    assert r["excluding_reads"]==r["total"]-r["cache_reads"]
baseline=rows('through-20-december.tsv')
periods=list(map(integer_row,baseline[:-1]))
assert sum(periods, Counter())==integer_row(baseline[-1])
for r in periods:
    check(r)
    assert r['input']==r['cache_reads']+r['cache_writes']+r['other_input']
    assert r['workers']==r['native']+r['matched_launch']+r['older_launch']
for row in rows('final-days.tsv'):
    x=integer_row(row)
    growth=x["input"]+x["output"]
    periods[-1].update(author=x["new_main"], workers=x["new_workers"],
         sessions=x["new_main"]+x["new_workers"], input=x["input"],output=x["output"],
         cache_reads=x["cache_reads"], total=growth,excluding_reads=growth-x["cache_reads"])
total=sum(periods,Counter())
keys='sessions author workers warmups unassigned input cache_reads output'.split()
print("Period", *keys,sep='\t')
for row,r in zip(baseline,[*periods,total],strict=True):
    check(r)
    print(row["period"], *(r[k] for k in keys),sep='\t')
assert [total[k] for k in keys]==[3190,140,3034,14,2,14653135333,14123226189,57627224]
assert [(round(r["input"]/1e6),round(r["output"]/1e6,1)) for r in periods]==[(3542,27.0),(4273,12.8),(6838,17.8)]

models = rows("by-model.tsv")
assert len({r["model"] for r in models}) == len(models) == 16
main = ["Legacy Anthropic models", "GPT-5.4", "GPT-5.5", "GPT-6 Astra",
        "GPT-6.3 Astra", "Other GPT models", "Gemini family"]
printed = {name:Counter() for name in main}
for row in models:
    key = row["model"]
    if key not in main:
        assert key.startswith("GPT-")
        key = "Other GPT models"
    printed[key].update(integer_row(row))
printed['Total'] = sum(printed.values(), Counter())
assert printed['Total'] == Counter({key:total[key] for key in ('sessions', 'input', 'output')})
print('Model or family\tSessions\tInput (millions)\tOutput (millions)')
for name, data in printed.items():
    print(name, data['sessions'], f"{data['input']/1e6:,.2f}",
          f"{data['output']/1e6:.3f}", sep='\t')
