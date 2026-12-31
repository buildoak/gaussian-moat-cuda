// Convert the Pandoc body to a self-contained article. The material in the
// archive needs a stock TeX distribution and the included vector drawings.
import {title,subtitle,author,date,need,checkPublic} from './assembly.mjs';

const preamble = String.raw`% !TeX program = xelatex
% Keep assets/ beside paper.tex. Run XeLaTeX until references stabilize.
\documentclass[11pt,a4paper]{article}
\usepackage[margin=1in,headheight=15pt,headsep=12pt,footskip=29pt]{geometry}
\usepackage{xcolor,amsmath,amssymb,iftex}
\ifPDFTeX
  \usepackage[T1]{fontenc}
  \usepackage[utf8]{inputenc}
  \usepackage{textcomp}
\else
  \usepackage{unicode-math}
  \defaultfontfeatures{Scale=MatchLowercase}
  \defaultfontfeatures[\rmfamily]{Ligatures=TeX,Scale=1}
\fi
\usepackage{lmodern}
\ifPDFTeX\else
  \setmonofont[Scale=.92,BoldFont=lmmonolt10-bold.otf]{lmmono10-regular.otf}
\fi
\usepackage{microtype}
\UseMicrotypeSet[protrusion]{basicmath}
\usepackage{longtable,booktabs,array,calc,graphicx,float,caption,needspace,titlesec,fancyhdr}
\usepackage[unicode,hidelinks]{hyperref}
\usepackage{bookmark}
\IfFileExists{xurl.sty}{\usepackage{xurl}}{}
\urlstyle{same}
\colorlet{ink}{black}
\colorlet{sea}{black}
\colorlet{mute}{black}
\colorlet{ruleblue}{black}
\colorlet{reference}{black}
\hypersetup{pdftitle={${title}},pdfauthor={${author}},
  pdfsubject={${subtitle}},
  pdfkeywords={Gaussian primes, bounded steps, tile operators, CUDA},
  hidelinks}
\floatplacement{figure}{H}
\captionsetup{font=small,labelfont={bf,color=sea},labelsep=period,justification=justified,singlelinecheck=false,skip=6pt}
\newcounter{none}
\providecommand{\tightlist}{\setlength{\itemsep}{0pt}\setlength{\parskip}{0pt}}
\setlength{\parskip}{3pt plus 1pt minus .5pt}
@@RHYTHM@@
\let\footnotesize\small
\setlength{\parindent}{0pt}
\setlength{\intextsep}{7pt plus 2pt minus 2pt}
\clubpenalty=10000
\widowpenalty=10000
\displaywidowpenalty=10000
\brokenpenalty=10000
\emergencystretch=3em
\raggedbottom
% Keep the notes at the foot even on deliberately short pages.
\ifdefined\IfSocketPlugExistsT
  \IfSocketPlugExistsT{build/column/outputbox}{space-footnotes-floats}{%
    \AssignSocketPlug{build/column/outputbox}{space-footnotes-floats}}
\fi
\setcounter{secnumdepth}{-1}
\setcounter{tocdepth}{5}
\bookmarksetup{depth=5}
\titleformat{\section}{\color{ink}\Large\bfseries\raggedright}{}{0pt}{}
\titleformat{\subsection}{\color{ink}\large\bfseries\raggedright}{}{0pt}{}
\titleformat{\subsubsection}{\color{sea}\normalsize\bfseries\raggedright}{}{0pt}{}
\titlespacing*{\section}{0pt}{16pt}{10pt}
\titlespacing*{\subsection}{0pt}{14pt plus 3pt minus 2pt}{6pt}
\titlespacing*{\subsubsection}{0pt}{11pt plus 2pt minus 2pt}{5pt}
\pagestyle{fancy}
\fancyhf{}
% Mark each chapter and each appendix.
\renewcommand{\sectionmark}[1]{}
\renewcommand{\subsectionmark}[1]{}
\fancyhead[L]{\footnotesize\textcolor{mute}{\nouppercase{\rightmark}}}
\fancyhead[R]{\footnotesize\hyperref[tilecontents]{Contents}\hspace{1.4em}\hyperref[tileindex]{Figures}}
\fancyfoot[C]{\small\thepage}
\renewcommand{\headrule}{{\color{ruleblue}\hrule height .35pt width \headwidth\vskip-.35pt}}
\newcommand{\maprow}[3]{%
  \noindent\hyperref[#1]{\makebox[3.1em][l]{\textbf{#2}}\textcolor{ink}{#3}%
    \enskip\textcolor{ruleblue}{\dotfill}\enskip\pageref*{#1}}\par}
\newcommand{\mapgroup}[1]{\vspace{3pt}\noindent\textcolor{ink}{\textbf{#1}}\par}
\title{${title}}
\author{${author}}
\date{${date}}
\renewcommand{\maketitle}{%
  \thispagestyle{plain}
  \vspace*{3mm}
  \begin{center}
  {\LARGE Global Connectivity in Implicit Graphs\\[.2em]via Independent Local Computations\par}
  \vspace{2.5mm}
  {\Large\itshape ${subtitle}\par}
  \vspace{1.6mm}
  {\large ${author}\par}
  \vspace{-.3mm}
  {\includegraphics[width=21mm]{assets/btw-research.pdf}\par}
  \vspace{.1mm}
  {\small ${date}\par}
  \end{center}
  \vspace{3mm}}
\begin{document}
\maketitle
`;

// Keep the printed map on one sheet. The PDF outline includes every level.
function contents(paper,titles) {
  const rows = [String.raw`\markright{Global Connectivity in Implicit Graphs}
\section{How to read this paper}\label{tilecontents}
\newcommand{\gotoSec}[1]{\hyperref[tilesec:#1]{\S#1}}
\newcommand{\stepref}[2]{\noindent\hyperref[tilesec:#1]{%
  \makebox[2.74em][l]{\textbf{#1}}#2\enspace\dotfill\enspace\pageref*{tilesec:#1}}\par}
\begingroup
\linespread{1}\fontsize{10pt}{14.2pt}\selectfont
\setlength{\parskip}{4pt}
We came to this problem through engineering and a certain fondness for difficult problems. Computational mathematics is familiar ground. In analytic number theory we are very much guests.
\par
In the best traditions of overengineering, we have tried to make one paper serve three readers. We appear to have written a monograph. All three routes begin with \gotoSec{1}. For the distinction between finding a barrier and reaching it, see \gotoSec{1.4} and \gotoSec{1.5}. For the choice of radius in the census see \gotoSec{6.2.1}.
\par
\textbf{Computational mathematics.} Compare earlier methods in \gotoSec{2}. Read \gotoSec{3.1} and the opening of \gotoSec{3.2}, then join two reports by hand in \gotoSec{3.2.5}. For the full scan continue through \gotoSec{3.4.2}. The checks and experiments are in \gotoSec{5} and \gotoSec{6}.
\par
\textbf{The mathematical argument.} Read \gotoSec{3.1}, the opening of \gotoSec{3.2} and the example in \gotoSec{3.2.5}. Follow the proof from \gotoSec{4.1} and the assumptions in \gotoSec{4.2} to \hyperref[tileres:14]{Theorem~14 on p.~\pageref*{tileres:14}}. For Lean see \gotoSec{4.9}.
\par
\textbf{Implementation.} Continue with \gotoSec{3.1}. Follow one job through \gotoSec{3.2}, lay out the grid in \gotoSec{3.3}, combine the answers in \gotoSec{3.4} and schedule the work in \gotoSec{3.5}. Appendices A and B give the details.
\par
For other graphs see \gotoSec{4.10} and \gotoSec{7.6}. The link at the \hyperref[tilecall:A.1]{end of \S3.2.1} leads to \hyperref[tilesec:A.1]{A.1} on dividing the prime search among GPU threads. Both ends of each note link back to its main discussion. From any other reference, use your reader’s \emph{Previous View} command to retrace your steps.
\par
\emph{A note on dates.} We began work on the algorithm in March 2026 and published code and results on GitHub as we went. By December the general problem had been settled and some of our code had already found a use in another researcher's work (\gotoSec{2.6}).\par
\endgroup
\subsection*{Contents}
\begingroup\linespread{1}\fontsize{10pt}{10.75pt}\selectfont
\setlength{\parskip}{0pt}
\renewcommand{\maprow}[3]{\noindent\hyperref[#1]{%
  \ifx\relax#2\relax\else\makebox[1.4em][l]{\textbf{#2}}\fi#3%
  \hspace{.28em}\dotfill\hspace{.28em}\pageref*{#1}}\par}
\noindent\begin{minipage}[t]{.56\linewidth}\setlength{\parskip}{0pt}`];
  // The numbered sections sit beside the unnumbered back matter.
  const chapters = paper.headings.filter(h => h.depth === 1 && !/^[A-F]$/.test(h.id));
  const firstBack = chapters.find(h => !h.id);
  for (const h of chapters) {
    if (h === firstBack) rows.push('\\end{minipage}\\hfill%',
      '\\begin{minipage}[t]{.405\\linewidth}\\setlength{\\parskip}{0pt}');
    rows.push('\\maprow{' + h.key + '}{' + (h.id || '') + '}{' + titles.get(h.key) + '}');
  }
  rows.push('\\maprow{tileindex}{}{Figures}', '\\end{minipage}\\par', '\\endgroup',
    '\\subsection*{Technical appendices}', '\\begingroup\\small\\noindent');
  // Rebalance the two columns as the measurement appendix grows.
  const columns = [['A','B','C'], ['D','E','F']];
  for (const [k,letters] of columns.entries()) {
    rows.push('\\begin{minipage}[t]{.492\\linewidth}\\setlength{\\parskip}{0pt}\\linespread{1.0}\\fontsize{10pt}{10.9pt}\\selectfont');
    for(const [i,letter] of letters.entries()) {
      const group = paper.groups.find(g => g.letter === letter);
      if (i) rows.push('\\vspace{3pt}');
      rows.push('\\hyperref[tilesec:' + letter + ']{\\textbf{' + letter + '. ' + group.nameOnMap + '}}\\par');
      for (const [j,id] of group.units.entries()) rows.push('\\stepref{' + id + '}{' + group.topics[j] + '}');
    }
    rows.push('\\end{minipage}' + (k === 0 ? '\\hfill%' : '\\par'));
  }
  rows.push('\\endgroup');
  return rows.join('\n');
}
function figureMap(figures) {
  const rows = [String.raw`\markright{Global Connectivity in Implicit Graphs}
\section{Figures}\label{tileindex}
\begingroup
\small
\setlength{\parskip}{0pt}
\linespread{1.0}\fontsize{10pt}{11pt}\selectfont`];
  for (const f of figures) {
    const entry = f.number ? f.label : '\\emph{' + f.caption + '.} ' + f.label;
    rows.push('\\maprow{' + f.key + '}{' + (f.number || '') + '}{' + entry + '}');
  }
  rows.push('\\endgroup');
  return rows.join('\n');
}

// A source locator inside a citation (for instance Tsuchimura's Figure 6)
// must never turn into an internal link. Skip balanced arguments of these
// commands and inline mathematics. Process the remaining prose, including
// the inside of figure captions and paragraphs that also contain citations.
function prose(line, replace) {
  const skip = /\\(?:href|url|texttt|hyperref|ref|label|tag)\{|\\\(/g;
  let start = 0, result = '', token;
  while ((token = skip.exec(line))) {
    const pos = token.index;
    let end = skip.lastIndex;
    if (token[0] === '\\(') {
      const close = line.indexOf('\\)',end);
      end = close < 0 ? line.length : close + 2;
    } else {
      const args = token[0] === '\\href{' ? 2 : 1;
      for (let i = 0; i < args; i++) {
        if (i) end++;
        let depth = 1;
        while (depth && end < line.length) {
          const c = line[end++];
          if (c === '\\') end++;
          else if (c === '{') depth++;
          else if (c === '}') depth--;
        }
      }
    }
    result += replace(line.slice(start,pos)) + line.slice(pos,end);
    start = skip.lastIndex = end;
  }
  return result + replace(line.slice(start));
}

function linker(paper, latex) {
  const results = new Map([...latex.matchAll(/^\\textbf\{(Lemma|Theorem|Proposition|Corollary) (\d+)\b/gm)]
    .map(m => [m[2],m[1]]));
  const equations = [...latex.matchAll(/\\tag\{(4\.\d+)\}/g)].map(m => m[1]);
  const tables = [...latex.matchAll(/^\\emph\{Table ([\dA-F]+\.\d+)\. /gm)].map(m => m[1]);
  const figures = new Map(paper.figures.map(f => [String(f.sourceId),f]));
  const sections = new Set(paper.headings.map(h => h.id));
  const kind = String.raw`(?:§§?|(?:\b(?:Sections?|Appendix|Appendices|Figures?|Tables?|Lemmas?|Theorems?|Propositions?|Corollary|Corollaries) ))`;
  const number = String.raw`(?:\d+|[A-F])(?:\.\d+)*\b`;
  const pattern = new RegExp('(' + kind + ')(' + number + ')((?:--| and |, |, and )' + number + ')*|\\((4\\.\\d+)\\)','g');
  function target(type,n) {
    let key, printed = n;
    if (type === '(' && equations.includes(n)) key = 'tileeq:' + n;
    if (/^§|^Section|^Append/.test(type) && sections.has(n)) key = 'tilesec:' + n;
    if (/^Table/.test(type) && tables.includes(n)) key = 'tiletab:' + n;
    if (/^Figure/.test(type) && figures.has(n)) {
      key = figures.get(n).key;
      printed = figures.get(n).number;
    }
    if (results.get(n) === type.trim().replace(/s$/,'')) key = 'tileres:' + n;
    need(key, 'Unresolved ' + type + n);
    return {key,printed};
  }
  return line => prose(line, text => text
    .replace(/\b(Two neighbouring tiles|Worked example|Two certificates)\b/g,(s) => {
      const f = paper.figures.find(f => f.caption === s);
      return f ? '\\hyperref[' + f.key + ']{' + s + '}' : s;
    })
    .replace(pattern,(match,type,n,more,equation) => {
    if (/^(Lemma|Theorem|Corollary|Proposition)/.test(type) && !/^\d+$/.test(n)) return match;
    if (equation) return '\\hyperref[' + target('(',equation).key + ']{' + match + '}';
    // A number after a singular reference can begin an unrelated clause.
    const plural = type.endsWith('s ') || type === '§§';
    const first = target(type,n);
    const rest = match.slice(type.length+n.length);
    const suffix = plural || rest.startsWith('--') ? rest.replace(new RegExp(number,'g'), id => {
      const t = target(type,id);
      return '\\hyperref[' + t.key + ']{' + t.printed + '}';
    }) : rest;
    return '\\hyperref[' + first.key + ']{' + type.replace(' ','~') + first.printed + '}' + suffix;
  }));
}

// Preserve the numbered pseudocode and its indentation. Use the math
// font for operators absent from Latin Modern Mono.
function codeRow(line) {
  const step = line.match(/^\s*(\d+)( +)(.+)$/);
  need(step, 'Expected a numbered pseudocode line: ' + line);
  const symbols = {'←':'\\(\\leftarrow\\)','≤':'\\(\\le\\)','−':'\\(-\\)','²':'\\({}^2\\)',
    '…':'\\ldots{}','–':'\\textendash{}','’':"'"};
  const code = step[3].replace(/[\\{}_&%#$]/g,'\\$&').replace(/[←≤−²…–’]/g,s => symbols[s]);
  return '\\textcolor{sea}{' + step[1] + '} & \\hspace*{' + (step[2].length-2) + 'em}' + code + '\\\\';
}
const heading = /^\\((?:sub)*section)(\*?)\{(.+)\}\\label\{[^}]+\}$/;
const prompts = [
  ['\\textbf{The information in the reports.}', 20],
  ['\\textbf{A whole band at a time.}', 19],
  ['\\textbf{Our public implementation.}', 16],
  ['There is one danger in crossing out ', 21],
  ['For each port write down ', 21],
  ['For active neighbours ', 6],
  ['\\textbf{Size of the frontier.}', 10],
  ['\\textbf{Where does the answer change?}', 12],
  ['\\textbf{Dividing the work.}', 10],
  ['Keep the inner circle fixed. \\textbf{What is the largest', 12],
  ['In the first row we can write out the route.', 9],
  ['The reported results distinguish', 15],
  ['\\textbf{Let us make both certificates.}', 28],
  ['\\textbf{Which kernel does what?}', 15],
  ['We can number groups before constructing ports.', 6],
  ['In December 2026 we sent', 8],
  ['\\textbf{From circles to row intervals.}', 16],
  ['\\textbf{Can we save six entries?}', 10],
  ['For a meeting at ', 9],
  ['At the \\(A\\)--\\(B\\) interface', 6],
  ['Three CUDA streams handle', 8],
  ['\\textbf{Complete-run pseudocode.}', 32],
  ['The union of the sections over', 7],
  ['We had been taking the smallest ranks', 6],
  ['\\textbf{What to preserve.}', 8],
  ['\\textbf{Can we afford to forget anything else?}', 20],
  ['Here \\(C=\\lfloor\\sqrt K\\rfloor=6\\)', 9],
  ['\\textbf{How long did the counting take?}', 20],
  ['\\textbf{What did the checks cover?}', 9],
  ['\\textbf{Checking the whole disk.}', 35],
  ['\\textbf{What does the final maximum establish?}', 26]
];

export function layout(paper, latex) {
  const titles = new Map(), matches = latex.split('\n').map(l => l.match(heading)).filter(Boolean);
  need(matches.length === paper.headings.length, 'One or more headings lost in Pandoc.');
  for (const [i,h] of paper.headings.entries()) {
    const title = matches[i][3];
    need(!h.id || title.startsWith(h.id+'. ') || title.startsWith('Appendix '+h.id+'. '),
      'Heading mismatch: ' + h.title);
    titles.set(h.key, title.replace(/^(?:Appendix )?[1-7A-F](?:\.\d+)*\. /,''));
  }
  const link = linker(paper,latex);
  const noteNames = {A:'CUDA implementation', B:'Host implementation', C:'Verification', D:'Measurements', E:'Mathematical detail', F:'Lean formalisation'};
  const details = new Map(paper.placements.map(p => [p.id, p]));

  let headingIndex = 0, figureIndex = 0, current, literal = false, bibliography = false;
  const lines = latex.split('\n'), tables = new Map();
  // Jump to the first row. Keep the table and caption together in both orders.
  for (const [i, line] of lines.entries()) {
    const table = line.match(/^\\emph\{Table ([\dA-F]+\.\d+)\. /);
    if (!table) continue;
    const from = lines.lastIndexOf('\\begin{center}', i);
    need(from >= 0 && lines[i - 2] === '\\end{center}' && !tables.has(from),
         'No table for caption ' + table[1]);
    tables.set(from, table[1]);
  }
  const body = lines.map((line,i) => {
    // Break before short phrases as a unit, especially before a display.
    line = line.replace('from \\(I\\) to \\(O\\).', 'from \\(I\\) to~\\(O\\).')
      .replace('and \\(40\\).', 'and~\\(40\\).')
      .replace('has radius below \\(B\\),', 'has radius~below~\\(B\\),')
      .replace('crossing test we sent', 'crossing test~we~sent')
      .replace('on either side.', 'on~either~side.')
      .replace('still agree (\\texttt{same})', 'still agree~(\\texttt{same})')
      .replace('now begins at 46.', 'now begins~at~46.')
      .replace('The tile owns \\(5\\,644\\)', 'The tile owns~\\(5\\,644\\)')
      .replace('can overlap (§C.5)', 'can~\\mbox{overlap}~(§C.5)')
      .replace('a square without it.', 'a square~without~it.');
    if (tables.has(i)) return '\\noindent\\begin{minipage}{\\linewidth}\n' +
      '\\phantomsection\\label{tiletab:' + tables.get(i) + '}\n' + line;
    if (line === '\\contentsmap') return contents(paper,titles);
    if (line === '\\clearpage' && lines[i+2] === '\\contentsmap') {
      return ['\\vspace{8mm}', '{\\small',
        '\\hyperref[tilecontents]{How to read this paper and contents\\enskip\\pageref*{tilecontents}}\\qquad ' +
        '\\hyperref[tileindex]{Figures\\enskip\\pageref*{tileindex}}\\par}',
        '\\clearpage'].join('\n');
    }
    if (line === '\\figuremap') return figureMap(paper.figures);
    const noteLine = line.match(/^\\(note|back)line\{([A-F]\.\d+)\}$/);
    if (noteLine) {
      const [,direction,id] = noteLine;
      const {topic,origin,returnTarget} = details.get(id);
      const call = direction === 'note';
      const key = call ? returnTarget : 'tileend:' + id;
      const target = call ? 'tilesec:' + id : returnTarget;
      const desc = call ? id + '\\enspace ' + topic : 'Back to \\S' + origin;
      return '\\par\\nobreak{\\footnotesize\\itshape\\noindent\\phantomsection\\label{' + key +
        '}\\hyperref[' + target + ']{' + desc + ', p.~\\pageref*{' + target + '}}\\par}';
    }
    if (line === '\\begin{verbatim}') {
      literal = true;
      return '\\begin{center}\\small\\begin{tabular}{@{}r@{\\quad}>{\\ttfamily}l@{}}';
    }
    if (line === '\\end{verbatim}') { literal = false; return '\\end{tabular}\\end{center}'; }
    if (literal) return codeRow(line);
    // Keep the overview and the two neighbours on a single sheet.
    if (line === '\\begin{figure}' && paper.figures[figureIndex]?.sourceId === 11)
      return '\\Needspace{.76\\textheight}\n' + line;
    const asset = line.match(/^\\includegraphics.*\{(assets\/[\w-]+\.pdf)\}$/);
    if (asset) {
      current = paper.figures[figureIndex++];
      need(current?.asset === asset[1], 'Unexpected illustration ' + asset[1]);
      // Leave space for the conclusion and return link below these illustrations.
      if (['assets/island-crossing.pdf','assets/bridge.pdf'].includes(current.asset))
        line = line.replace('width=1\\linewidth','width=.96\\linewidth');
      // Older graphicx releases do not recognise the new alt option.
      const anchor = current.number ? '' : '\\phantomsection\\label{' + current.key + '}\n';
      return anchor + line.replace(/,alt=\{.*\}\]\{assets\//,']{assets/');
    }
    if (line.startsWith('\\caption{')) {
      need(current, 'Caption without a drawing.');
      if (!current.number) return link(line).replace('\\caption{',
        '\\caption*{\\textbf{\\textcolor{sea}{' + current.caption + '.}} ');
    }
    if (line === '\\end{figure}') {
      need(current, 'Unmapped figure.');
      const label = current.number ? '\\label{' + current.key + '}\n' : '';
      current = undefined;
      return label + line;
    }
    const m = line.match(heading);
    if (m) {
      const h = paper.headings[headingIndex++], at = paper.placements.find(p => p.id === h.id);
      const title = m[3];
      if (h.depth === 1) bibliography = title === 'References';
      // Allow room for the algorithm or worked example following a heading.
      // Keep the question that motivates TileOp with the example that raises it.
      const reserve = h.id === '2.7' ? 40 :
        h.id === 'D.10' ? 33 :
        h.id === '6.5.4' ? 19 :
        h.id === '4.10' ? 31 :
        h.id === '7.6' ? 18 :
        h.id === 'A.3' ? 14 :
        h.id === 'A.4' ? 18 :
        h.id === 'A.5' ? 21 :
        h.id === '3.3' ? 14 :
        h.id === '4.7' ? 15 :
        h.id === 'B.1' ? 17 :
        h.id === 'B.2' ? 19 :
        h.id === 'B.2.4' ? 35 :
        h.id === 'F.4' ? 37 :
        h.id === 'F.3' ? 15 :
        h.id === '4.9' ? 30 :
        h.id === 'F.1' ? 16 :
        h.id === 'C.4' ? 11 :
        h.id === 'D.3' ? 14 :
        7;
      let prefix = h.depth === 1 || ['6.5.6','6.6','7.5','7.6','D.9.1'].includes(h.id) ? '\\clearpage\n' : '\\Needspace{' + reserve + '\\baselineskip}\n';
      if (h.depth === 1) prefix += '\\markright{' + (/^[A-F]$/.test(h.id) ?
        'Appendix ' + h.id + '. ' + noteNames[h.id] : title) + '}\n';
      if (m[2]) prefix += '\\phantomsection\n';
      let tag = '\\' + m[1] + m[2] + '{' + title + '}';
      // The abstract belongs to the title page. Leave body headings unchanged.
      if (headingIndex === 1 && h.title === 'Abstract') {
        tag = '\\subsection*{\\makebox[\\linewidth][c]{Abstract}}';
      }
      const parts = title.split(' and ');
      if (h.depth === 1 && title.length >= 49 && parts.length === 2) {
        const join = parts[0].length < parts[1].length ? ' and\\\\' : '\\\\and ';
        tag = '\\section[' + title + ']{' + parts.join(join) + '}';
      }
      if (at) {
        const family = noteNames[at.id[0]];
        const back = '\\hyperref[' + at.returnTarget + ']{Back to \\S' + at.origin +
          ', p.~\\pageref*{' + at.returnTarget + '}}';
        // Land on the precise return link, including from the PDF outline.
        prefix += '\\par\\addvspace{9pt}\\phantomsection\\label{' + h.key + '}\\nobreak\n' +
          '\\addcontentsline{toc}{subsection}{' + title + '}\\nobreak\n' +
          '\\hrule height .4pt\\nobreak\\vspace{3pt}\\nobreak\n' +
          '{\\noindent\\small\\textsc{' + family + '}\\hfill\\emph{' + back +
          '}\\par}\\nobreak\\vspace{-7pt}\\nobreak\n';
        return prefix + '\\subsection*{' + title + '}';
      }
      return prefix + tag + '\\label{' + h.key + '}';
    }
    if (line.startsWith('\\addcontentsline{toc}{subsection}{Abstract}')) return '';
    if (bibliography) return line.replace(/DOI (10\.\d+\/)([\w.]*\d)\./g,'DOI~$1\\allowbreak\\mbox{$2}.');
    if (line.startsWith('\\addcontentsline')) return line;
    if(line.startsWith('\\textbf{The size of the calculation.}')) return '\\Needspace{10\\baselineskip}\n'+link(line);
    const proof = line.match(/^\\textbf\{(?:Lemma|Proposition|Corollary|Theorem) (\d+)\b/);
    if (proof) return '\\Needspace{5\\baselineskip}\n\\phantomsection\\label{tileres:' + proof[1] + '}\n' +
      proof[0] + link(line.slice(proof[0].length));
    // Keep short prompts with their arguments, especially the hypotheses
    // on the bound. These reserves are line counts, independent of folios.
    const lead = prompts.find(([start]) => line.startsWith(start));
    if (lead) return '\\Needspace{' + lead[1] + '\\baselineskip}\n' + link(line);
    // Table rows belong together. Budget for a header and the wrapped cells.
    if (line.startsWith('\\begin{longtable}')) {
      const last = lines.indexOf('\\end{longtable}',i);
      need(last > i, 'No end of table.');
      const rows = lines.slice(i,last);
      const room = rows.includes('Radii') ? 10 :
        rows.includes('Work relevant to the report') ? 12 :
        last - i >= 15 ? 14 : 7;
      return '\\Needspace{' + room + '\\baselineskip}\n' + line;
    }
    if (line.startsWith('Valid reports for ') && line.endsWith('\\\\'))
      return link(line) + '\\addlinespace[4pt]';
    line = line.replace(/ \\\(\\square\\\)$/, '~\\(\\square\\)');
    const table = line.match(/^\\emph\{Table ([\dA-F]+\.\d+)\. (.*)\}$/);
    if (table) return '\\vspace{-5pt}{\\small\\textcolor{sea}{\\textbf{Table ' + table[1] + '.}} ' +
      link(table[2]) + '\\par}\\vspace{5pt}\n\\end{minipage}\\par';
    if (/\\tag\{4\.\d+\}/.test(line)) return line.replace(/\\tag\{(4\.\d+)\}/g, '$&\\label{tileeq:$1}');
    if (/^[A-Z]/.test(line) && line.length < 100 && !lines[i+1] && lines[i+2]?.startsWith('\\['))
      line = '\\Needspace{6\\baselineskip}\n' + line;
    return link(line.replace(/\bdriver\/CUDA\b/g, 'driver/\\allowbreak{}CUDA'));
  }).join('\n');
  need(figureIndex === paper.figures.length, 'One or more drawings lost in Pandoc.');

  const rhythm = '\\linespread{1}\\setlength{\\parskip}{4pt plus 1pt minus .5pt}';
  // Keep file names and Lean identifiers intact in running prose. The raw
  // algorithm rows are already in tabular boxes and must travel verbatim.
  const typeset = body.replace(/^\d+ & .*|\\texttt\{[^{}]+\}/gm,
    s => s.startsWith('\\texttt') ? '\\mbox{' + s + '}' : s);
  // The opening coordinate and a run of long Lean identifiers leave few line breaks.
  const adjusted = typeset.split('\n').map(line =>
    line.startsWith('Take the left tile ') || line.startsWith('In \\mbox{\\texttt{TwoContacts.lean}}')
      ? '\\begingroup\\spaceskip=3.62pt plus 2.05pt minus 1.47pt ' + line + '\\par\\endgroup'
      : line).join('\n');
  const tex = preamble.replace('@@RHYTHM@@',rhythm) + adjusted + '\n\\end{document}\n';
  checkPublic(tex,'paper.tex');
  need(!/\\(?:input|include|write18|openin|openout)\b/.test(tex),'Non-standalone TeX.');
  return tex;
}
