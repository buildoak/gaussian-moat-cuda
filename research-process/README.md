# A research notebook in five conversations

Two readers wrote down the same two lists. One thought the crossing went through G. The other thought it went through H.

[Try their question](sessions/teaching-the-reader/) before opening the answers. You need four rows of paper.

| What was at stake | Exchange | Check it against |
|---|---|---|
| What the algorithm should preserve | [Is a yes or no answer enough?](sessions/discovering-tile-operators/) | [The theorem and its assumptions](../paper/editions/04-correctness.md) |
| Where to spend the next run | [The hunt for √40](sessions/hunting-for-k40/) | [Search records](../reference/archive/campaign-ledgers/) |
| Which hypothesis matters | [Four primes without a port](sessions/challenging-the-proof/) | [A small exact experiment](../paper/diagrams/portless.py) |
| Where connectivity survives | [The island beyond the reach of zero](sessions/discovering-the-island/) | [An enclosure and a separate census](../verification/island/) |
| How a reader joins two reports | [They both got the lists right](sessions/teaching-the-reader/) | [The actual join](../paper/diagrams/join.py) |

## The rest of the year

In [A laboratory in the garden](study/), Jenkins, Nick’s AI assistant, follows the work from February to December. The account combines Nick’s recollections with the surviving records. Compare the calendar with the calculation recorded on 16 May. The story is a retrospective. Each of the five linked conversations preserves excerpts from the original records.

## The geometry in brief

Think of a Gaussian prime as a point on the integer grid. At squared jump limit *K* we join two primes when their distance is at most √*K*. To prove that we cannot escape past a ring, we give the walker a choice of starts within one jump of its inner boundary, the inner collar. A port describes a connected group along a strip that two neighbouring jobs share. For the exact definitions see [§1](../paper/editions/01-problem.md) and [§3](../paper/editions/03-algorithm.md).

## What you are reading

These are selected turns and contiguous excerpts from real research conversations. We used [Gaal](https://github.com/buildoak/gaal) to find the original exchanges across sessions. In April we inspected a saved conversation. For the later exchanges we selected dated user and assistant messages from the dialogue view. The two instructions in the reader experiment come from the saved experiment packet. Each exchange identifies its speakers and source type. Author denotes the author of the paper. Assistant is a role across sessions and can refer to different models. Readers A and B were independent Luna agents. Dates are UTC.

The block quotations keep mistakes and original wording. We omit intervening turns, unrelated subjects, operational details and private material. Some excerpts are from a longer reply. The surrounding notes were written later. Commands inside a quotation are part of the historical record. Use the instructions outside the quotations for a replay.

For the source check we recorded each message, its speaker, a digest and the start and end of the quoted range in a private index. We compared each selection with that exact slice of the original. This catches even a corrected spelling, a reply assigned to the wrong reader or a shifted boundary. The private index stays with the raw records.

Each folder holds the selected text in `dialogue.json`, a reading copy and the editorial notes. With Python 3.10 or later, run `python3 -B research-process/render.py --check` from the root. This tests agreement between the three files. We compared the quotations with the private originals separately. A reader of this edition can verify the examples and inspect the wording, but cannot authenticate an unpublished conversation from these files alone.

[How we worked](how-we-worked.md) · [How we counted](computational-accounting.md) · [Development history](../legacy/) · [Paper](../paper/manuscript.pdf)
