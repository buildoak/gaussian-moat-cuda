# I have ten minutes. What can I check?

Take the four green dots in [Figure 66](../paper/figures/split.svg).
Put the impala on any of them. I don't mind which. Where can it get
to in a jump of six? How about the next jump?

From the root of this repository, with Python 3.10 or later and Lean
4.22.0 installed, run

```sh
python3 -B formal/island/shore/run.py --four
```

Look for `PASS Pebble.lean`. [The last four theorems](island/shore/Pebble.lean)
are worth reading alongside the picture. The impala can get out if I let
it jump as far as $\sqrt{40}$. It even has a choice of how to line itself
up for the jump. Does it have a choice of where to take off from?

## Pick one

Each line below starts from the repository root. None needs a GPU,
a Lake build or a download once you have the tools.

| I would like to check | Run |
|---|---|
| [Why did the first column need one more square?](corners/#and-how-many-did-i-open) | `python3 -B formal/corners/run.py --small` |
| [Are there three different ways of getting in with two tickets?](island/tickets/) | `python3 -B formal/island/tickets/run.py` |
| [Can the same prime have two different prices?](distance/pages/) | `python3 -B formal/distance/pages/run.py --five` |

For the last one I have written two numbers on a prime in [Appendix D.4](../paper/figures/two-routes.svg).
Try one correct number on the wrong drawing. The test in [Five.lean](distance/pages/Five.lean)
rejects it. Now pick another pair of numbers, keep the difference of one
and try again. How much of the claim have you checked?

## A little longer

* [The argument in §4](README.md#run-the-proofs) and the rest of the library.
  Run `python3 -B formal/check.py`. The file [Read.lean](Read.lean) gives
  the order I'd read the statements in.
* [One walk per pixel](corners/#can-i-see-all-307200-walks).
  Run `python3 -B formal/corners/step49.py`. It has to account for all
  307,200 shortest walks. It doesn't need a list of 307,200 walks.
  Move both ends of the detour with `python3 -B formal/corners/counter.py`.
  Why did that bring **both** counts down below 80,000?
* [What if the two GPU letters don't tell the truth?](farm/)
  Run `python3 -B formal/farm/replay.py`. This checks the two actual
  letters and the mathematics behind them, all the way to the 512 bytes.
  Change the question to [a prime which isn't on a port](locations/)
  and try `python3 -B formal/locations/run.py`.

## And if I leave it overnight?

Have a look at the [individual walks](paths/checked.csv) and the
[other examples](replays.csv). Pick one. For instance, to check why
I couldn't have saved a 577th jump, you'll need a C++17 compiler
with 128-bit integers as well. Run

```sh
python3 -B formal/distance/pages/run.py
```

This one checks both walks and all the prices. For [the island](island/shore/)
and [the long walk back to the other side of the line](inlet/), set aside
several GB of disk space and many CPU hours. You may need rather more than
one night.

For [the three fastest crossings](corners/eight/) run
`python3 -B formal/corners/eight/complete.py --jobs 2`. Ask for
`--jobs 1` if you'd like to check the rows one at a time.

The last `Source SHA-256` printed by each command in [replays.csv](replays.csv)
identifies the exact Lean inputs. Sort the module names, including the imported
`TileOp` modules. For each one feed the name, a zero byte, the Lean source
bytes and another zero byte to SHA-256, in that order. Use LF line endings.
For the walks in [paths/](paths/) we keep a separate list of individual file
digests.

To keep the proof files from any example in `replays.csv`, add `--out`
and the name of a new directory outside the repository. Most of these
drivers also take `--sources`. That stops **before** Lean checks anything.
A matching digest means you're trying to prove the same thing.
