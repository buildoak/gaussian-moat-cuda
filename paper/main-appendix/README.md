# Building the paper

[Independent Tile Operators for Gaussian Moat Computation](paper.pdf) is one continuous paper. The source is divided into short files because that is how I worked on it. The two indexes in the PDF will take you to the relevant section or drawing.

## Read or change a section

| Source | Contents |
|---|---|
| [Opening](front.md) · [1](01-problem.md) · [2](02-related-work.md) | The problem, the trap in the annulus test, and why I wanted a different unit of work |
| [3](03-algorithm.md) | How to go from a piece of the plane to a tile report, and how to read a few billion of them |
| [4](04-correctness.md) · [5](05-campaign-methodology.md) | What the mathematical construction guarantees, and how we go about checking a real execution |
| [6](06-results-performance.md) · [7](07-further-work.md) | The experiments, what I learned later, and what I would try next |
| [A](appendix-a-cuda.md) · [B](appendix-b-composition-execution.md) | GPU kernels, worked reports, host composition and scheduling |
| [C](appendix-c-verification.md) · [D](appendix-d-additional-results.md) | The checks, timings, mistakes and additional calculations |
| [E](appendix-e-proof-details.md) · [F](appendix-f-lean.md) | The arithmetic and the guide to the formal proofs |
| [End matter](back.md) | Acknowledgements, use of AI, references |

[references.bib](references.bib) contains bibliographic records for the works at the end of the paper. For this paper and the software use [CITATION.bib](../../CITATION.bib).

## Make the PDF

The build uses Node, Pandoc, `rsvg-convert` from librsvg, Tectonic and Poppler's `pdfinfo`, `pdftotext`, `pdffonts` and `pdfimages`. Include `zip` and `unzip` for the standalone TeX archive. No Node packages are needed. The December build used Node 26.4.0, Pandoc 3.9, librsvg 2.62.1, Tectonic 0.15.0 and Poppler 26.02.0. The drawings use Arial, Helvetica or Liberation Sans.

From this directory run

```sh
bash build.sh --source-zip
bash build.sh --check
```

On the first build Tectonic may fetch TeX support files. With a populated cache, add `--offline` to the first command. The build uses the saved [SVG masters](../figures/) and checks the type size of the figure labels. To rebuild the drawings themselves use [these instructions](../figures/README.md).

`--check` reads the PDF back, checks pagination, text boundaries, embedded fonts, destinations, captions, references, footnotes, displayed results and source hashes. It writes `assembly-audit.json` and `page-map.md`. It is a typesetting check. [Check the data](../evidence/) and [build the proofs](../../formal/) separately.

To work on one section, for instance, run `bash build.sh --only=03-algorithm`. Run the full build again for the final layout. Edit the module sources, the artwork or [the builder](build.mjs). The combined `paper.md` and `paper.tex` are overwritten.

## Share just the typesetting source

The build also produces `paper-source.zip`. It contains `paper.tex` and the PDF figures it needs under `assets/`. Extract it into an empty directory and keep that layout. From there run

```sh
TZ=UTC SOURCE_DATE_EPOCH=1797465600 tectonic --untrusted paper.tex
```

The date in that command is 17 December 2026 at 00:00 UTC. The build fixes it for repeatability. Different TeX resources, font substitutions and graphics libraries can still affect the output. The archive is for typesetting only. For the computational supplement, keep the repository revision as well.
