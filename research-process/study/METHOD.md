# Reading the accounts

[Study](README.md) · [Days](days.csv) · [Weeks](weeks.csv) · [Cases](cases.csv) · [Earlier timing study](durations.csv)

## Reproduce the public part

From the repository root, with Python 3.12 or later, run

```sh
python3 -B research-process/study/study.py
python3 -B research-process/study/study.py --week 2026-05-16
python3 -B paper/evidence/usage/check.py
```

The first command checks the daily series, compares the totals with the manuscript's [period tables](../../paper/evidence/usage/), checks that all the case files exist and rebuilds the weekly table and both calendars in memory. The second also lists the dates and source files for the week containing the date supplied. The third checks the separate breakdown by model. To replace the two derived files after a deliberate change, use `study.py --write`.

The underlying sessions are private. A reader can reproduce our arithmetic and follow selected decisions back to the repository. The public data cannot establish that we selected every relevant conversation or assigned every token to the right project.

## From conversations to days

We used [Gaal](https://github.com/buildoak/gaal) to locate sessions and recover their relationships. We reused the [paper's selection](../../paper/evidence/usage/README.md) including the relevant portions of conversations that ranged over several projects. We stopped immediately before **21:23 UTC on 22 December 2026**. Work on the release and on this study falls outside that window.

- Of 3,190 sessions, 2,754 had an existing count attributable to one UTC date. We used that count directly. For the other 436 we placed usage increments on the dates of the recorded events, then reconciled the totals with the earlier account. Final counts on streamed responses are attributed to the response. Repeated cumulative readings contribute only the increment.
- A lead is a conversation involving the author. Of 3,034 assigned workers, 2,360 had a parent link. For 350 the evidence came from a matching launch, and for 324 from older assignment records. Nested work counts once per worker. The other 16 sessions are 14 automatic warm-ups and two unclassified sessions.
- For each role, `new_*` counts first appearances in the selected usage. A conversation may have begun earlier. `lead_days`, `worker_days` and `other_days` count one per session per date with recorded activity. One worker seen on three days adds one start and three worker-days. On a single day those fields count the active sessions. An active lead conversation does not require the author to be typing that day.
- `input` includes `cache_reads` once. `input_less_reads` subtracts that column and still includes any reported cache writes. `output` includes reported reasoning once. The role columns partition input and output. Counters vary by provider and tell us neither how much original material was written nor what it cost.
- The 300 rows run from 26 February to 22 December inclusive. Missing dates within that range are filled with zeros. Weeks start on Monday. The first week contains four calendar dates, the last one full day and part of Tuesday. A week with zero recorded activity is still a row. The top calendar counts new workers, the bottom counts output across all roles. The outline marks the day we recorded the May result.
- `selected_cases` counts entries in [the case index](cases.csv) by the date of a surviving record. A date can mark a snapshot, an experiment or a discussion. A case may concern work spanning many weeks and may include a later explanation. We did no automatic labelling of discoveries or failures. Zero cases means we selected none that week.

## The separate timing study

The cutoff here is **18:17:54 UTC on 20 December**. This leaves out the last 318 new workers and any further activity in the earlier sessions. The three period labels follow [the earlier census](../../paper/evidence/usage/through-20-december.tsv). They group whole assignments. The calendar instead divides usage at midnight UTC.

We used a recorded duration for 310 workers, paired start and finish records for 1,108, the last usage observation for 41 with an open end, and a log span for 1,257. The columns are `timed`, `paired`, `through_last_usage` and `log_span`. All 1,257 log spans are in the first period. Long pauses can enter a span and an open end can miss later work. These data do not support a claim that one generation of agents was faster than another.

The columns `native`, `matched_launch` and `older_launch` describe the three sources of assignment evidence. `of_which_nested` is included in the first. All time fields ending in `_ms` are in milliseconds. Average the two middle values and divide by 60,000 for the median in minutes. Divide total elapsed milliseconds by the number of workers and by 60,000 for the mean. The total row uses the middle pair in the pooled observations. The individual spans remain private. We can check the sums from these tables but cannot recover a pooled median from three medians.

## What could change our conclusions?

A missing worker record could change the answer for 16 May. A date in local time could move part of the scan to a different day. The [ledger](../../reference/archive/campaign-ledgers/k40-w524288-fine-and-855000001-audit-20260516.md) and the [conversation](../sessions/hunting-for-k40/) establish what was recorded on that date. Neither measures the work of the people who made the calculation possible.

The cases were chosen after we knew their outcomes. To estimate how often an agent catches a mistake we would need a sampling rule, a denominator of comparable opportunities and a way of finding mistakes the agents missed. For the reader experiment we would also need a comparison group given a second reading without the table. This study supplies examples one can test and a record of the scale of the work.
