# They both got the lists right

Two AI readers worked independently. Try their third question before reading either answer. It changes a detail of the construction in §3.3.

**Experiment packet · 2026-12-22 · packet excerpt**

> 3. In a different geometry the left strip spans rows 20–29, the right 21–30. Each vertical list runs bottom to top. In their common rows the ports are F,G,H in order, plus an isolated P on row 20 and Q on 30 outside those rows. The left third entry reaches the inner collar, the right third reaches the outer. What do those entries establish about a crossing? State both lists, the third ports and the reasoning.

<details>
<summary>Compare the two first attempts</summary>

**Reader A · 2026-12-22 · excerpt**

> 3. The lists are left [P,F,G,H] and right [F,G,H,Q]. Match F, G, H by their common rows, not by list position. The left third common-row port H reaches the inner collar; the right third common-row port H reaches the outer. Since the matched H is connected across the shared strip, these reports establish a crossing.

**Reader B · 2026-12-22 · excerpt**

> 3) Bottom-to-top lists: left [P,F,G,H], right [F,G,H,Q]. The third entries are G and G in the shared rows. Since left G reaches the inner collar and right G reaches the outer, the aligned ports establish a crossing.

</details>

## One more instruction

**Experiment packet · 2026-12-22 · packet instruction**

> Diagnostic only, same limits. Without tools or feedback from anyone else, set out question 3 as a four-row table. Columns: original report position 1 through 4, left port, right port, left mark if given, right mark if given. Keep every entry in each report. Then state the conclusion supported by the table and your reasoning. Maximum 85 words. No other tasks.

<details>
<summary>Open the two written tables</summary>

**Reader A · 2026-12-22 · full reply**

> | Position | Left port | Right port | Left mark | Right mark |
> |---:|---|---|---|---|
> | 1 | P | F | — | — |
> | 2 | F | G | — | — |
> | 3 | G | H | inner | outer |
> | 4 | H | Q | — | — |
>
> The table alone does not establish a crossing. The collar marks belong to different ports: left G and right H. Aligning the common rows gives left F/G/H with right F/G/H at positions 2–4 versus 1–3; the marks are on G and H, so no shared port is shown reaching both collars.

**Reader B · 2026-12-22 · full reply**

> | Position | Left port | Right port | Left mark | Right mark |
> |---|---|---|---|---|
> | 1 | P | F | — | — |
> | 2 | F | G | — | — |
> | 3 | G | H | inner | outer |
> | 4 | H | Q | — | — |
>
> The table does not support a crossing: left G and right H are different ports. The inner and outer marks are on separate entries, and the prompt gives no link between those entries.

</details>

## Where did the crossing go?

Look at position three *before* you discard the two end rows. The left mark is on G. The right mark is on H. We would have to know something else to connect them. The reports alone allow a crossing and also allow its absence.

In our actual construction the jobs have to agree on an entire common strip. [Join two such reports](../../../paper/diagrams/join.py) and compare the aligned case with these two lists.

Both readers changed their answers when the task changed. Two responses do not measure the effect on human readers or isolate the cause of the error. Gaal recovered the answers. The task headers had empty payloads, so we quote the questions from the preserved experiment packet. The earlier questions and replies are omitted.

[Verbatim text in JSON](dialogue.json) · [Editorial notes](notes.md) · [More episodes](../../README.md)
