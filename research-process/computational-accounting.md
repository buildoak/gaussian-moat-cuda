# Counting sessions

[Read the study](study/) · [Daily figures](study/days.csv) · [Weekly figures](study/weeks.csv) · [Methods](study/METHOD.md)

The units in the paper are sessions and tokens. A session may contain many questions. A worker may be called back several times. Counting it again on each recall would inflate the number of workers.

| Through 22 December 2026 at 21:23 UTC | Count |
|---|---:|
| Lead sessions | 140 |
| Assigned workers | 3,034 |
| Automatic warm-ups | 14 |
| Unclassified | 2 |
| **Total sessions** | **3,190** |
| Input tokens | 14,653,135,333 |
| Of those, recorded as cached | 14,123,226,189 |
| Output tokens | 57,627,224 |

The totals end at the manuscript cutoff. Later work on the repository falls outside the count. These figures describe activity. They do not tell us how many distinct ideas or independent checks we obtained.

From the repository root run

```sh
python3 -B paper/evidence/usage/check.py
```

Compare the [periods](../paper/evidence/usage/through-20-december.tsv), [additional activity](../paper/evidence/usage/final-days.tsv) and [model totals](../paper/evidence/usage/by-model.tsv). The check reconciles the tables before rounding. See the [counting rules](../paper/evidence/usage/) for sessions spanning several projects and workers recalled across the cutoff. The estimate of human hours is a separate judgement.
