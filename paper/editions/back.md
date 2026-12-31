# Software and computational records {-}

In the [Paper I repository](https://github.com/buildoak/gaussian-moat-cuda/tree/paper-i-2026-12-24), start with \texttt{RELEASE.md}. It identifies the original manuscript, the programs (revision \texttt{0dc75486329e}) and the separate inputs. The two experiments below need only the editable paper sources and Python.

**Two small experiments.** In the editable sources, run `python3 -B paper/diagrams/join.py` with no additional libraries. It generates the primes in Figure 19, constructs the two lists and joins them. Then it moves the outer circle from radius 47 to 48. The two lists stay the same. The outer marks in byte 212 change. To check the example after Lemma 8, run \texttt{python3 -B paper/diagrams/portless.py}.

**The algorithm.** Each job writes one 256-byte report. It contains four lists of connections, two sets of marks and a status byte (§A.4). In \texttt{paper/evidence/reports} we reconstruct, among others, the only one of nearly $2.69$ billion reports in the scan at $K=40$ which required a 113th entry.

**The proof.** To read the statements of §4 alongside their formal counterparts, start with \texttt{formal/Read.lean}. The proof of the main theorem is in \texttt{formal/TileOp/Theorem.lean}. Section F.1 gives the correspondence between steps of the argument and files.

**The computations.** Start in \texttt{paper/evidence/tested-source}. Choose a row of Table 6.2, reconstruct the source files used for it and identify the executable and the records it produced. To check the positive answer, take the shorter walk in \texttt{paper/evidence/witnesses}. All $10\,331$ jumps can be verified without a GPU. The checks of the three longer walks in §D.4 are in \texttt{formal/paths}.

**The comparisons.** In \texttt{verification}, the directories \texttt{compare-paths} and \texttt{compare-curves} give our two checks of Tinsman's certificates (§6.2.2). To repeat our independent merge of the 64 strips in §D.5 one needs the separate archive \texttt{tileop-k32-cuts.tar.xz} or a fresh calculation of the strips.

**The additional experiments.** The data for the drawings include the integer counts for all $15\,778$ widths, the two walks of §6.5.5, the list of individual deletions, and the local check for Figure 78. Checking the arithmetic in these tables is much less work than repeating the searches. In particular, the two walks alone cannot establish that there is no third way across.

For Figure 84 run \texttt{python3 -B paper/diagrams/inward.py}. It checks the possible first jumps from $U$ and the walk to the outer collar. The sources and recorded output for Table D.11 are in \texttt{paper/evidence/components}. Its \texttt{check.py} verifies the arithmetic without repeating the full searches.

For Figure 82 the editable sources include the $62\,635$ jumps of §6.6, the outline and the records of the census and separation check.

**The work on the paper.** The model totals and the arithmetic for the account of AI use are in \texttt{paper/evidence/usage}. Selected exchanges appear in \texttt{research-process}. The full records remain private.

# Thanks {-}

Well, this was quite a journey. Switching from *we* to *I* for a bit.

I had a very good time working on this problem. Educational, character-building and occasionally quite mind-boggling, particularly when it came to the analytical proofs.

I would like to thank my parents, my sisters and my friends for their infinite love, faith and support. A great many of the things I like about this paper I can trace back to you. Quite a lot of how I approach problems, how I think about them and around them, and where I look for leverage has been shaped by the most important people in my life.

Babushka Marina and Dedushka Sasha, when I was little you told me every day that I would grow up to be a great inventor and “the CEO of flying saucers”.

Thank you both for being so wonderfully certain of my genius, for encouraging it and for loving that part of me unconditionally.

I would like to thank John Tinsman for the remarkably timely publication of his paper. It occurred to me upon reading it that I should probably sit down and finish mine, instead of waiting another month to reread it with a fresh mind.

Reading [purplesyringa’s blog](https://purplesyringa.moe/blog/) gave me a considerable appetite for squeezing the last few bytes and bits out of the protocol by which our tiles report their findings. A single byte per tile amounts to nearly 2.7 GB in one of our experiments.

Thank you, Fero, for helping me rediscover my enthusiasm and a good deal of my faith in the world when I needed it most.

Thank you, Lu, for the endlessly interesting and inspiring conversations that helped me through the last, and by far the hardest, mile of finishing this paper.

I should also thank the summer of 2026, Benchakiti Park in Bangkok, a V60, some very good coffee beans from Yemen, GABA tea and, quite unexpectedly, a blocked GitHub account.

*Let’s see them block a mathematics paper*, I thought at the time.

And Nobuyuki Tsuchimura. I have spent a considerable part of this year thinking about which primes he could afford to throw away.

# On the use of AI {-}

By the end of 2026 I suppose it is fairly obvious that AI had something to do with the production of this manuscript.

Quite how much is a story in itself.

In February 2026 a little [terminal renderer of Gaussian splats](https://github.com/buildoak/tortuise) I had written went viral. While I was enjoying the rather unusual experience of watching the stars accumulate on GitHub, my account got suspended.

Being reasonably upset and unreasonably rebellious, I took particular pleasure in the thought that I had just found something nobody could ever block.

Mathematics.

One of my favourite books as a boy was John Derbyshire’s *Prime Obsession*. I have had a somewhat disproportionate interest in prime numbers ever since. My trusty agents had already given some thought to my strengths, weaknesses and rather deeply ingrained engineering habit of looking for leverage. They thought I might be of some use in the search for abc triples, on the Busy Beaver problem or on the Gaussian moat problem.

Naturally I picked the last one. It seemed the closest I could get to the Riemann hypothesis from my favourite book.

Incidentally, I had managed to go from Gaussian splats to Gaussian primes without leaving the month of February.

Things escalated somewhat.

There were hundreds of experiments, including a considerable amount of hill climbing in the space of CUDA implementations on a \$250 potato of a computer, my Jetson Orin Nano.

On the morning of 21 March, over a cheeseburger in Sandakan, I enquired how long one of the experiments was going to take.

About 57 years.

I spent the better part of the day explaining to my agents, with the aid of a freshly written mathematical description in \LaTeX, how we could start looking for a moat several hundred million units away from zero.

The new implementation passed its tests.

Guess where it started.

Zero.[^sandakan]

Had I managed to get my research throttled by Anthropic before it became fashionable?

I eventually put Codex in charge.

There were days of this sort. There were days spent almost entirely with a fountain pen and a piece of paper. Days of experimentation, days of trying to understand what on earth we had just discovered and, eventually, a surprising number of days spent writing this paper.

The models changed. The software I used to talk to them changed. The way I organised their work, the things I trusted them with and the things I insisted on checking myself changed considerably.

The Gaussian moat problem remained.

\clearpage

It became something of a litmus test for every new arrangement I could think of for working with agents. In the process I built a private system of my own for coordinating them, which I call Jenkins.

By the small hours of 23 December 2026 I could account for **$3\,190$ sessions** devoted to this problem. I took part in 140. In $3\,034$ an agent had been sent off to do a job. The remaining 16 were 14 automatic warm-ups and two queries whose origin I could no longer establish.[^jenkins]

Between us we had consumed 14.65 billion input tokens and produced 57.6 million output tokens. Of the former, 14.12 billion were read from a cache.

In fairness to the paper, we did read it more than once.

\begin{center}
\small
\setlength{\tabcolsep}{9pt}
\renewcommand{\arraystretch}{1.12}
\begin{tabular}{@{}lrrr@{}}
\toprule
& & \multicolumn{2}{c}{Tokens, millions}\\
\cmidrule(lr){3-4}
Model or family & Sessions & Input & Output\\
\midrule
Legacy Anthropic models & $1\,363$ & $2\,601.65$ & $18.819$\\
GPT-5.4 & $333$ & $808.38$ & $5.530$\\
GPT-5.5 & $564$ & $4\,254.60$ & $12.332$\\
GPT-6 Astra & $115$ & $886.18$ & $3.100$\\
GPT-6.3 Astra & $384$ & $5\,868.29$ & $14.315$\\
Other GPT models & $412$ & $231.50$ & $3.280$\\
Gemini family & $19$ & $2.54$ & $0.252$\\
\midrule
Total & $3\,190$ & $14\,653.14$ & $57.627$\\
\bottomrule
\end{tabular}
\end{center}

I estimate my own contribution at 600–800 hours, including a fair amount of thinking that took place between messages.

The agents helped me explore algorithms, write and optimise the CUDA code, conduct experiments, hunt for counterexamples, develop and formalise the proofs and prepare the figures and text of this manuscript. Astra Pro supplied the interval argument in §7.5 and the starting primes for the two searches in §D.9.1. I take responsibility for the results.

Occasionally I went to considerable trouble to make sure an agent knew *less*.

Take §3.2.5. Having spent months thinking about tile reports, I had become singularly unqualified to judge how difficult it was to understand one for the first time. We gave fresh AI agents different versions of the explanation, one apiece, and a new pair of reports to join. Another agent marked their answers without knowing who had read which version.

One reader matched all three pairs of ports correctly and still joined the wrong groups.

I would have learnt very little by asking whether the explanation was clear.

I have been trying to think of a good way to convey what having access to all this machinery feels like.

When I was eight, I wrote a letter to Santa Claus asking him for a laboratory. A proper one. There was quite enough room for it in my parents’ garden.

It has taken a little longer than I expected.

I have my laboratory now.

And I am very happy.

[^sandakan]: Alas, [my account of these events](https://www.nickoak.com/posts/flowers-for-dry-claude/) appeared in March. Anthropic introduced the [restriction on AI research](https://www.anthropic.com/news/expanding-safeguards-ai-research) in June and [later apologised](https://www.wired.com/story/anthropic-responds-to-backlash-on-claudes-secret-sabotage-on-ai-research/) for failing to disclose it. We appear to have achieved the slowdown independently.

[^jenkins]: We count conversations, including unsuccessful attempts. An agent can receive several assignments in one session. From the count on 20 December we followed the two dedicated manuscript conversations and their workers to 01:23 Dubai time on 23 December 2026. We attribute each session to its recorded model. Providers differ in how they count tokens. We computed totals before rounding. The editable sources give the breakdown.

# References {-}

\begingroup
\linespread{1}\small
\setlength{\parskip}{2pt plus .5pt}

## Gaussian primes and the moat problem {-}

K. Conrad. [The Gaussian Integers](https://kconrad.math.uconn.edu/blurbs/ugradnumthy/Zinotes.pdf#page=33). See Theorem 9.9.

P. Erdős. [Problems and Results on Combinatorial Number Theory III](https://doi.org/10.1007/BFb0063064). In *Number Theory Day*, Lecture Notes in Mathematics **626**, 43–72, 1977. See [p. 69](https://web.archive.org/web/20241212042457id_/https://renyi.hu/~p_erdos/1977-27.pdf#page=27).

T. F. Bloom. [Erdős Problem 952](https://www.erdosproblems.com/952).

Zoo de La Palmyre. [Impala](https://www.zoo-palmyre.fr/en/impala). For the length of a jump in §1.2.

## Periodic sieves, random models and the general theorem {-}

E. Gethner and H. M. Stark. [Periodic Gaussian Moats](https://doi.org/10.1080/10586458.1997.10504616). *Experimental Mathematics* **6**, 289–292, 1997.

I. Vardi. [Prime Percolation](https://doi.org/10.1080/10586458.1998.10504373). *Experimental Mathematics* **7**, 275–289, 1998. See [§§6–7](https://empslocal.ex.ac.uk/people/staff/mrwatkin/zeta/vardi2.pdf#page=10).

C. Hammarsten, R. Helmreich, A. Krishnan, J. Meier and N. Schmitz. [Persistent Homology and Random Models of the Gaussian Primes](https://topology.nipissingu.ca/tp/reprints/v56/tp56001.pdf#page=2). *Topology Proceedings* **56**, 1–24, 2020.

J. Merikoski, reporting joint work with J. Maynard. [On the Gaussian Moat Problem](https://ems.press/content/serial-article-files/46986?nt=1#page=46). In [*Analytic Number Theory*](https://doi.org/10.4171/OWR/2022/50), *Oberwolfach Reports* **19**, 2940–2942, 2022.

OpenAI. [Bounded-Step Walks on Gaussian Primes](https://github.com/openai/math/blob/adc7f1241b42e322a6451854ab7e4b4c146bf78a/preprints/Bounded-Step-Walks-on-Gaussian-Primes-September-26-2026/paper.pdf). Preprint, 26 September 2026. See also the [Lean formalisation](https://github.com/openai/math/blob/adc7f1241b42e322a6451854ab7e4b4c146bf78a/lean/OAI/NumberTheory/GaussianMoat/Main.lean#L99-L103).

OpenAI. [Sharing AI progress in mathematics](https://openai.com/index/sharing-ai-progress-in-mathematics/). Release announcement, 6 October 2026.

Y. Zhang. [Bounded step walks on irreducibles in quadratic orders](https://doi.org/10.5281/zenodo.23249743). Zenodo, version 1.0, 8 October 2026.

R. Popescu. [Bounded-Step Walks on Irreducibles in Quadratic Number Fields](https://hexagonmath.org/pdf/2612.00582v1). Hexagon 2612.00582v1, dated 29 November 2026.

## Searches and certificates {-}

J. H. Jordan and J. R. Rabung. [A Conjecture of Paul Erdős Concerning Gaussian Primes](https://doi.org/10.1090/S0025-5718-1970-0256976-8). *Mathematics of Computation* **24**, 221–223, 1970.

E. Gethner, S. Wagon and B. Wick. [A Stroll Through the Gaussian Primes](https://doi.org/10.1080/00029890.1998.12004889). *American Mathematical Monthly* **105**, 327–337, 1998.

N. Tsuchimura. [Computational Results for Gaussian Moat Problem](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf). University of Tokyo, METR 2004–13, March 2004. Our page and section numbers refer to this report. [Journal version](https://doi.org/10.1093/ietfec/e88-a.5.1267) in *IEICE Transactions on Fundamentals* **E88-A**, 1267–1273, 2005.

S. Prasad. [Walks on Primes in Imaginary Quadratic Fields](https://arxiv.org/abs/1412.2310v1). arXiv:1412.2310v1, 2014.

H. Florez and A. Cárdenas-Avendaño. [A Computer-Based Approach to Study the Gaussian Moat Problem](https://doi.org/10.1007/978-3-030-61702-8_33). In *Applied Informatics*, CCIS **1277**, 481–492, 2020.

Z. Engberg. [Gaussian Integer Sieve](https://github.com/zebengberg/gaussian-integer-sieve/tree/7b9ddb39d7ba906789702f680571efd86b67c8f2). Software, revision `7b9ddb3`, 30 January 2021.

Erdős Problem a Day. [Erdős Problem 952. Gaussian moat problem](https://erdosproblemaday.com/report/952). Working report, §3, consulted 20 December 2026.

N. M. P. S. K. Bandara. [Step-Norm Thresholds and Prime-Walk Connectivity in the Eisenstein Integers](https://doi.org/10.5539/jmr.v18n3p101). *Journal of Mathematics Research* **18**, 101–113, 2026.

J. Tinsman. [Gaussian Prime Moat Certificates: K20–K40](https://doi.org/10.5281/zenodo.24600452). Zenodo, 27 November 2026.

J. Tinsman. [Exact Gaussian Moat Points to $K=40$ with Verifiable Certificates Using Adaptive Corridors](https://doi.org/10.20944/preprints202612.0779.v1). Preprints.org, version 1, 8 December 2026.

\clearpage

## Connected components and information at a boundary {-}

A. Hajnal, W. Maass and G. Turán. [On the Communication Complexity of Graph Properties](https://doi.org/10.1145/62212.62228). *STOC*, 186–191, 1988. See the matrix on [p. 187](https://igi-web.tugraz.at/PDF/38.pdf#page=2).

D. A. Bader and J. JáJá. [Parallel Algorithms for Image Histogramming and Connected Components with an Experimental Study (Extended Abstract)](https://doi.org/10.1145/209936.209950). *PPoPP*, 123–133, 1995.

N. R. Moloney and G. Pruessner. [Asynchronously Parallelized Percolation on Distributed Machines](https://doi.org/10.1103/PhysRevE.67.037701). *Physical Review E* **67**, 037701, 2003.

I. Mező. [The $r$-Bell Numbers](https://cs.uwaterloo.ca/journals/JIS/VOL14/Mezo/mezo9.pdf#page=2). *Journal of Integer Sequences* **14**, Article 11.1.1, 2011.

R. van Bevern, R. G. Downey, M. R. Fellows, S. Gaspers and F. A. Rosamond. [Myhill–Nerode Methods for Hypergraphs](https://doi.org/10.1007/s00453-015-9977-x). *Algorithmica* 73 (2015), 696–729. See [Definition 3.6](https://arxiv.org/abs/1211.1299v5).

O. Štava and B. Beneš. [Connected Component Labeling in CUDA](https://doi.org/10.1016/B978-0-12-384988-5.00035-8). In *GPU Computing Gems Emerald Edition*, 569–581, 2011. See [§35.3](https://www.cs.purdue.edu/cgvlab/www/resources/papers/Stava-2011-Chapter_35_-_Connected_Component_Labeling_in_CUDA.pdf#page=4).

J. Chen, Q. Yao, H. Sabirin, K. Nonaka, H. Sankoh and S. Naito. [An Optimized Union-Find Algorithm for Connected Components Labeling Using GPUs](https://arxiv.org/abs/1708.08180v2). arXiv:1708.08180v2, 2017.

F. Bolelli, S. Allegretti, L. Lumetti and C. Grana. [A State-of-the-Art Review With Code About Connected Components Labeling on GPUs](https://doi.org/10.1109/TPDS.2024.3434357). *IEEE Transactions on Parallel and Distributed Systems* **37**, 885–904, 2026.

F. Dörfler and F. Bullo. [Kron Reduction of Graphs With Applications to Electrical Networks](https://doi.org/10.1109/TCSI.2012.2215780). *IEEE Transactions on Circuits and Systems I* **60**, 150–163, 2013.

T. J. Hardin and C. A. Schuh. [Fast finite element calculation of effective conductivity of random continuum microstructures: The recursive Poincaré–Steklov operator method](https://doi.org/10.1016/j.jcp.2017.04.021). *Journal of Computational Physics* **342**, 1–12, 2017.

## Primality tests and CUDA {-}

J. Feitsma, with data arranged and edited by W. Galway. [Tables of pseudoprimes and related data](https://web.archive.org/web/20250716032931/https://www.cecm.sfu.ca/Pseudoprimes/). Updated 25 April 2013.

W. Izykowski. [Deterministic variants of the Miller–Rabin primality test](https://miller-rabin.appspot.com/). See [J. Sinclair’s seven bases](https://miller-rabin.appspot.com/#records) of 20 April 2011 and the [filtered list of base-two strong pseudoprimes](https://miller-rabin.appspot.com/#links).

M. Forišek and J. Jančina. [Fast Primality Testing for Integers That Fit into a Machine Word](https://ceur-ws.org/Vol-1326/020-Forisek.pdf). *CEUR Workshop Proceedings* **1326**, 20–30, 2015. See §§2.2–3.

J. Sorenson and J. Webster. [Strong Pseudoprimes to Twelve Prime Bases](https://doi.org/10.1090/mcom/3134). *Mathematics of Computation* **86**, 985–1003, 2017. See [Theorem 1.1](https://arxiv.org/pdf/1509.00864#page=2).

A. Epstein. [FJ64\_262K implementation and witness table](https://github.com/Eppie/euler/blob/d45112ecb86e4cca7946d3062c4d30a129947168/bench/FJ64_262K.cc). `Eppie/euler`, revision `d45112ec`, 5 May 2019.

NVIDIA. [CUDA C++ Programming Guide](https://docs.nvidia.com/cuda/archive/12.4.1/cuda-c-programming-guide/index.html), 12.4.1, §§4.1–4.2 and 7.14.

NVIDIA. *CUDA Programming Guide*, 13.5. See [GPU Device Memory Spaces](https://docs.nvidia.com/cuda/archive/13.5.0/cuda-programming-guide/02-basics/writing-cuda-kernels.html#gpu-device-memory-spaces), §2.3.3, and [Data Races](https://docs.nvidia.com/cuda/archive/13.5.0/cuda-programming-guide/05-appendices/cuda-cpp-memory-model.html#data-races), §5.8.4.

\endgroup
