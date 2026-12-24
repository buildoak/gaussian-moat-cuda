# Building the paper

There is one manuscript. Its numbered sections give the argument. Software and computational records, Thanks, the account of AI use and the references close the main text. The six technical appendices follow. At the point of use a link gives the topic, number and page of the relevant subsection. The contents, figures and reading guide link to the same text.

## Starting from an archive of TeX sources

Extract `paper-source.zip` in an empty directory. Keep `assets/` beside `paper.tex`. With XeLaTeX in TeX Live 2025, run the following command twice, and again if the log asks for another pass.

```sh
xelatex -interaction=nonstopmode -halt-on-error -no-shell-escape paper.tex
```

The references are typeset in the file. There is no BibTeX pass. Each diagram is a vector PDF. The lab signature on the title page is a separate vector asset built from `btw-research.svg`. The source archive adds `00README.json` to identify the top-level file and the engine.

## Starting from this repository

From the repository root, with Node.js, Pandoc, librsvg, Poppler, Info-ZIP and XeLaTeX installed, run

```sh
bash paper/editions/build.sh --xelatex
bash paper/editions/build.sh --check
```

We used Node.js 26.4.0, Pandoc 3.9, librsvg 2.62.1, Poppler 26.02.0, Zip 3.0 and TeX Live 2025. Use a Unix shell and put `rsvg-convert`, `pdfinfo`, `pdfimages`, `pdffonts`, `pdftotext`, `zip` and `unzip` on your path. The [preamble](layout.mjs) lists the LaTeX packages, including the Latin Modern text, mono and mathematics fonts. The SVG text uses the [fonts indicated in the drawings](../figures/). Different installations may change line breaks or the exact bytes.

The commands above use the local tools. Building the paper requires no network, computational archives, compiler for GPU code or proof assistant.

Read `out/manuscript/paper.pdf`. Beside it are the assembled Markdown, standalone TeX, source archive, cross-reference map (`page-map.json`) and audit with hashes (`assembly-audit.json`). The check compares this build with its sources, verifies the PDF and checks each archived file against its local copy. For builds on different systems, compare the page maps and text. With an identical toolchain you can also compare the PDF files byte for byte.

## Trying the two reports first

No compiler, GPU, data download or external Python package is needed for this example. From the extracted root run

~~~sh
python3 -B paper/diagrams/join.py
~~~

This constructs the two facing lists of §3.2.5 by trial division and graph search. Find the repeated label in the right list. Follow its two partners in the left list. Increase the outer radius from 47 to 48 and check which marks change. The final pair of reports illustrates why two neighbours can establish a crossing yet cannot exclude one elsewhere.

The example after Lemma 8 can be checked with the same tools.

~~~sh
python3 -B paper/diagrams/portless.py
~~~

## An inward detour

The following checks use Python 3.12 and the standard library. They verify the walk from U, the arithmetic of the component counts and the positions of the annulus. To repeat the full enumeration separately, see [the two rectangles](../evidence/components/README.md).

~~~sh
python3 -B paper/diagrams/inward.py
python3 -B paper/diagrams/placement.py
python3 -B paper/evidence/components/check.py
~~~

## Reading and editing

Page 2 has three reading routes and a map linking to Theorem 14 and the 31 appendix subsections. Each appendix subsection links back to its point of departure from both ends. Page numbers and PDF destinations are recalculated at build time.

This folder contains the Markdown and the layout code. In a numbered section a marker such as `<!-- insert A.3 -->` generates the link to the corresponding appendix at that position. Each marker must occur once. A drawing has one permanent number in [figure-ids.json](figure-ids.json) or one name in [examples.json](examples.json). Refer to the permanent number in prose. The edition builder assigns consecutive printed numbers and changes the references to match. Use ordinary paragraph text for links. Equations, code, raw tables and citations retain their own literal numbers.

The [drawing masters](../figures/) are editable SVG. For the new calculations and the numeric checks used to draw them, see [the diagram sources](../diagrams/README.md). This archive is sufficient to edit, build and check the document. The software used to run the experiments, the full Lean development and the large experimental records are separate.

The [usage records](../evidence/usage/README.md) give the aggregate arithmetic for *On the use of AI*. For the island, see the walk, census summary, boundary file and separation check in [the drawing data](../diagrams/data/island/). The computational repository supplies the enumeration and verification programs.
