// =====================================================================
// System Design & Architecture: study-guide template
// Every guide imports this file: `#import "template.typ": *`.
// See CONTRIBUTING.md for how to add a new guide.
//
// Built around retrieval practice: read a section, then self-test from
// memory. Answers are collected automatically into a key at the end.
//
// Palette: Sanzo Wada, "A Dictionary of Color Combinations", combination 285
//   Light Brown Drab #b59392 · Burnt Sienna #ae5224 · Peach Red #f15a30 · Turquoise Green #b5decc
// None of the four is dark enough for body text, so the template derives inks from them:
// a deep drab-brown carries banners and headings, Burnt Sienna marks memorize boxes and
// synchronous arrows, Peach Red (deepened) marks traps and failure paths, Turquoise Green
// (deepened) marks exam tips and asynchronous arrows, and Light Brown Drab tints boxes.
// =====================================================================

// Fonts: the first one installed on your machine wins. Libertinus Serif and
// DejaVu Sans Mono ship with Typst, so the guides compile everywhere.
#let mono = ("JetBrainsMono NF", "Menlo", "DejaVu Sans Mono")
#let sans = ("Avenir Next", "Helvetica Neue", "Helvetica")
#let serif = ("Charter", "Georgia", "Libertinus Serif")

// ---- palette ----
#let wada-drab = rgb("#b59392")        // Light Brown Drab
#let wada-sienna = rgb("#ae5224")      // Burnt Sienna
#let wada-peach = rgb("#f15a30")       // Peach Red
#let wada-turquoise = rgb("#b5decc")   // Turquoise Green
#let c-ink = rgb("#3b2a27")            // Light Brown Drab, deepened to near-black brown: headings and banners
#let c-drab-ink = rgb("#7d5b5a")       // Light Brown Drab, deepened for text
#let c-sienna-ink = rgb("#963f17")     // Burnt Sienna, a touch darker for small text
#let c-peach-ink = rgb("#c2401b")      // Peach Red, deepened so it reads as text
#let c-turq-deep = rgb("#2e6f5a")      // Turquoise Green, deepened for text and banners

// guide accents: every guide picks one (white text sits on each)
#let c-req = wada-sienna               // 01 Requirements to components
#let c-evt = c-turq-deep               // 02 Events and microservices
#let c-beh = c-drab-ink                // 03 Events to components
#let c-bnd = c-peach-ink               // 04 Boundary refactoring
#let c-arc = rgb("#5a3f3b")            // 05 Choosing, validating, evolving
#let c-exam = c-ink                    // 06 Final exam playbook

// callouts: four distinct jobs
#let c-key = c-ink
#let c-trap = c-peach-ink
#let c-tip = c-turq-deep
#let c-mem = c-sienna-ink
#let c-muted = rgb("#6e5f5c")
#let c-code-bg = rgb("#fbf6f5")        // a whisper of Light Brown Drab

// diagram semantics shared with the trainer
#let c-sync = wada-sienna              // solid arrow: the caller waits
#let c-async = c-turq-deep             // dashed arrow: fire and forget
#let c-fail = c-peach-ink              // failure paths

#let lang-info = (
  txt: ("NOTES", c-muted),
  text: ("NOTES", c-muted),
  adr: ("ADR", c-sienna-ink),
  json: ("DATA", c-turq-deep),
)

// ---------------------------------------------------------------------
// Callouts
// ---------------------------------------------------------------------
#let callout(title, color, body) = block(
  width: 100%,
  breakable: true,
  fill: color.lighten(91%),
  stroke: (left: 3pt + color),
  inset: (x: 12pt, y: 9pt),
  radius: (right: 4pt),
  above: 12pt,
  below: 12pt,
)[
  #text(font: sans, weight: "bold", size: 8.5pt, fill: color.darken(15%), tracking: 0.5pt, upper(title))
  #v(-3pt)
  #body
]

#let key(body) = callout("Key idea", c-key, body)
#let trap(body) = callout("Common trap", c-trap, body)
#let tip(body) = callout("Exam tip", c-tip, body)
#let remember(body) = callout("Memorize this", c-mem, body)
// points at a course example by name ("L6 food delivery") without reproducing the slide
#let lecture(title, body) = callout("From the lecture · " + title, c-drab-ink, body)

// a scenario to analyse
#let case(title, body) = block(
  width: 100%,
  breakable: true,
  fill: wada-turquoise.lighten(70%),
  stroke: 1pt + c-turq-deep.lighten(40%),
  radius: 6pt,
  inset: (x: 14pt, y: 11pt),
  above: 14pt,
  below: 14pt,
)[
  #text(font: sans, weight: "bold", size: 9pt, fill: c-turq-deep, tracking: 0.5pt)[CASE · #upper(title)]
  #v(-2pt)
  #body
]

// a model answer, written the way you would on the test
#let model(body, title: "Model answer") = block(
  width: 100%,
  breakable: true,
  stroke: (paint: c-muted.lighten(30%), thickness: 0.8pt, dash: "dashed"),
  radius: 4pt,
  inset: (x: 13pt, y: 10pt),
  above: 12pt,
  below: 12pt,
)[
  #text(font: sans, weight: "bold", size: 8.5pt, fill: c-muted, tracking: 0.5pt, upper(title))
  #v(-3pt)
  #body
]

// every decision buys something and costs something: name both
#let tradeoff(buys, costs, left-label: "What it buys", right-label: "What it costs") = grid(
  columns: (1fr, 1fr),
  column-gutter: 10pt,
  block(width: 100%, fill: c-turq-deep.lighten(90%), stroke: (top: 2.5pt + c-turq-deep), inset: (x: 10pt, y: 8pt), radius: (bottom: 4pt))[
    #text(font: sans, weight: "bold", size: 8.5pt, fill: c-turq-deep.darken(10%))[#upper(left-label)]
    #v(-3pt)
    #buys
  ],
  block(width: 100%, fill: c-peach-ink.lighten(92%), stroke: (top: 2.5pt + c-peach-ink), inset: (x: 10pt, y: 8pt), radius: (bottom: 4pt))[
    #text(font: sans, weight: "bold", size: 8.5pt, fill: c-peach-ink.darken(10%))[#upper(right-label)]
    #v(-3pt)
    #costs
  ],
)

// field / value table used by adr() and contract()
#let _fields(title, color, rows) = block(width: 100%, breakable: true, above: 12pt, below: 12pt)[
  #text(font: sans, weight: "bold", size: 9pt, fill: color, tracking: 0.5pt, upper(title))
  #v(-4pt)
  #show table.cell: set text(font: serif, weight: "regular", size: 10pt)
  #table(
    columns: (auto, 1fr),
    fill: (x, _) => if x == 0 { color.lighten(90%) },
    stroke: 0.5pt + color.lighten(55%),
    inset: (x: 7pt, y: 5.5pt),
    ..rows.filter(r => r.at(1) != none).map(((k, v)) => (text(font: sans, weight: "bold", size: 8.5pt, k), v)).flatten(),
  )
]

// an Architecture Decision Record: five core sections plus Compliance and Notes (L6)
#let adr(title: "", status: "Accepted", ctx: none, options: none, decision: none, consequences: none, compliance: none, notes: none) = _fields(
  "ADR · " + title, c-sienna-ink,
  (("Status", status), ("Context", ctx), ("Options", options), ("Decision", decision), ("Consequences", consequences), ("Compliance", compliance), ("Notes", notes)),
)

// a component contract built from both views (L7): flow gives Reads/Writes, lifecycle gives the rest
#let contract(name: "", reads: none, writes: none, states: none, rules: none, failures: none, boundary: none) = _fields(
  "Contract · " + name, c-turq-deep,
  (("Reads", reads), ("Writes", writes), ("States", states), ("Rules", rules), ("Failures", failures), ("Consistency boundary", boundary)),
)

// ---------------------------------------------------------------------
// Self-test questions + automatic answer key
// ---------------------------------------------------------------------
#let qn = counter("selftest-q")
#let answers = state("selftest-answers", ())

#let q(question, answer) = {
  qn.step()
  context {
    let n = qn.get().first()
    answers.update(a => a + ((n, question, answer),))
    set par(justify: false)
    block(breakable: true, below: 11pt, grid(
      columns: (24pt, 1fr),
      column-gutter: 4pt,
      text(font: sans, weight: "bold", fill: c-mem)[Q#n],
      question,
    ))
  }
}

#let selftest(body) = block(
  width: 100%,
  breakable: false,
  stroke: 1pt + wada-drab,
  radius: 6pt,
  inset: (x: 13pt, y: 11pt),
  fill: wada-drab.lighten(85%),
  above: 16pt,
  below: 16pt,
)[
  #text(font: sans, weight: "bold", size: 9.5pt, fill: c-mem)[✎ SELF-TEST]
  #h(6pt)
  #text(font: sans, size: 8pt, fill: c-muted)[Cover the section above. Answer on paper, from memory, then check the answer key.]
  #v(5pt)
  #body
]

#let answer-key() = {
  pagebreak()
  heading(numbering: none)[Answer key]
  text(size: 9pt, fill: c-muted)[Mark each one ✓ or ✗. Re-read only the sections behind the ✗s, then redo those questions tomorrow. For "design it" questions, the answer shown is one strong answer; others earn full marks if they give the same kind of evidence.]
  v(6pt)
  set par(justify: false)
  context {
    for (n, question, answer) in answers.final() {
      block(breakable: true, below: 13pt, grid(
        columns: (26pt, 1fr),
        column-gutter: 4pt,
        text(font: sans, weight: "bold", fill: c-mem)[Q#n],
        [
          #block(below: 5pt, text(size: 8.5pt, fill: c-muted, question))
          #answer
        ],
      ))
    }
  }
}

// ---------------------------------------------------------------------
// Small helpers
// ---------------------------------------------------------------------
// two-column "weak answer vs strong answer" comparison
#let compare(wrong, right, wrong-label: "✗ Weak answer", right-label: "✓ Strong answer") = grid(
  columns: (1fr, 1fr),
  column-gutter: 10pt,
  block(width: 100%, inset: (x: 9pt, y: 7pt), radius: 4pt, fill: c-trap.lighten(93%))[#text(font: sans, weight: "bold", size: 8.5pt, fill: c-trap)[#wrong-label] \ #wrong],
  block(width: 100%, inset: (x: 9pt, y: 7pt), radius: 4pt, fill: c-tip.lighten(91%))[#text(font: sans, weight: "bold", size: 8.5pt, fill: c-tip)[#right-label] \ #right],
)

// a horizontal chain of steps:  A → B → C
#let flow(..steps, color: c-key) = {
  let s = steps.pos().map(st => box(
    fill: color.lighten(88%),
    stroke: 0.8pt + color.lighten(30%),
    radius: 4pt,
    inset: (x: 6pt, y: 5pt),
    text(font: sans, size: 8pt, st),
  ))
  block(width: 100%, above: 10pt, below: 10pt, align(center, s.join(text(fill: color, weight: "bold")[ → ])))
}

// a row of labelled cards (principles, moves, stages…); cells in a row share one height
#let cards(..items, color: c-key, cols: none) = {
  let its = items.pos()
  let n = if cols == none { its.len() } else { cols }
  block(breakable: false, width: 100%, above: 10pt, below: 10pt, grid(
    columns: (1fr,) * n,
    column-gutter: 7pt,
    row-gutter: 7pt,
    inset: (x: 8pt, y: 7pt),
    fill: color.lighten(90%),
    stroke: (top: 2.5pt + color),
    ..its.map(((title, body)) => [
      #set par(justify: false)
      #text(font: sans, weight: "bold", size: 9pt, fill: color.darken(10%), title)
      #v(-4pt)
      #text(size: 9pt, body)
    ]),
  ))
}

// summary sheet: always starts on a fresh page
#let summary(body) = {
  pagebreak(weak: true)
  heading(numbering: none)[Summary sheet]
  set text(size: 9.5pt)
  body
}

// ---------------------------------------------------------------------
// Main document function
// ---------------------------------------------------------------------
#let guide(title: "", subtitle: "", accent: c-key, exam: none, intro: none, body) = {
  set document(title: "System Design & Architecture: " + title + " Study Guide")
  set page(
    paper: "us-letter",
    margin: (x: 2cm, top: 2.3cm, bottom: 2cm),
    header: context {
      if here().page() > 1 {
        set text(font: sans, size: 8pt, fill: c-muted)
        [#title #h(1fr) System Design & Architecture]
        v(-5pt)
        line(length: 100%, stroke: 0.5pt + accent.lighten(50%))
      }
    },
    footer: context {
      set text(font: sans, size: 8pt, fill: c-muted)
      align(center, counter(page).display())
    },
  )
  set text(font: serif, size: 10.5pt, lang: "en", region: "ca")
  set par(justify: true, leading: 0.64em, spacing: 0.95em)
  set list(marker: text(fill: accent)[•], indent: 4pt)
  set enum(indent: 4pt)

  // ---- inline and block raw text (used for event names, fields and notes) ----
  show raw: set text(font: mono, ligatures: false, features: (calt: 0))
  show raw.where(block: false): it => box(
    fill: rgb("#f3ecea"),
    inset: (x: 3pt),
    outset: (y: 2.5pt),
    radius: 2pt,
    text(size: 0.9em, it),
  )
  show raw.where(block: true): it => {
    let lang = if it.lang == none { "" } else { it.lang }
    let (label, color) = lang-info.at(lang, default: ("NOTES", c-muted))
    block(
      width: 100%,
      breakable: true,
      fill: c-code-bg,
      stroke: (left: 3pt + color, rest: 0.5pt + rgb("#e6dad8")),
      radius: (right: 4pt),
      inset: (left: 11pt, right: 10pt, top: 9pt, bottom: 9pt),
      above: 10pt,
      below: 10pt,
    )[
      #place(top + right, dx: 4pt, dy: -6pt, text(font: sans, size: 6.5pt, weight: "bold", fill: color, tracking: 0.6pt, label))
      #set text(size: 8.6pt)
      #set par(justify: false, leading: 0.55em)
      #it
    ]
  }

  // ---- headings ----
  set heading(numbering: "1.1")
  show heading: set text(font: sans)
  show heading.where(level: 1): it => {
    v(16pt, weak: true)
    block(width: 100%, below: 12pt, breakable: false)[
      #if it.numbering != none {
        box(fill: accent, radius: 3pt, inset: (x: 7pt, y: 5pt), text(fill: white, weight: "bold", size: 13pt, counter(heading).display(it.numbering)))
        h(8pt)
      }
      #text(size: 17pt, weight: "bold", fill: c-ink, it.body)
      #v(-6pt)
      #line(length: 100%, stroke: 1.2pt + accent.lighten(40%))
    ]
  }
  show heading.where(level: 2): it => block(above: 15pt, below: 8pt, breakable: false)[
    #text(size: 12.5pt, weight: "bold", fill: accent.darken(10%))[#counter(heading).display(it.numbering) #h(4pt) #it.body]
  ]
  show heading.where(level: 3): it => block(above: 12pt, below: 6pt, text(size: 10.5pt, weight: "bold", it.body))

  // ---- tables ----
  set table(
    stroke: 0.5pt + rgb("#dccfcd"),
    inset: (x: 7pt, y: 6pt),
    fill: (_, y) => if y == 0 { accent.lighten(86%) } else if calc.even(y) { rgb("#fbf7f6") },
  )
  show table.cell.where(y: 0): set text(font: sans, weight: "bold", size: 9pt)
  show table: set par(justify: false)

  // ---- title block ----
  block(width: 100%, fill: accent, radius: 6pt, inset: (x: 20pt, y: 20pt))[
    #text(font: sans, size: 9pt, weight: "bold", fill: white.transparentize(20%), tracking: 1pt)[SYSTEM DESIGN & ARCHITECTURE · STUDY GUIDE]
    #if exam != none {
      h(1fr)
      box(fill: white.transparentize(15%), radius: 3pt, inset: (x: 6pt, y: 3pt), text(font: sans, size: 8pt, weight: "bold", fill: accent, exam))
    }
    #v(-2pt)
    #text(font: sans, size: 28pt, weight: "bold", fill: white, title)
    #v(-10pt)
    #text(font: sans, size: 11pt, fill: white.transparentize(10%), subtitle)
    #v(-4pt)
    #box(height: 4pt, width: 100%)[
      #grid(columns: (1fr, 1fr, 1fr, 1fr), column-gutter: 0pt,
        rect(width: 100%, height: 4pt, fill: wada-drab, stroke: none),
        rect(width: 100%, height: 4pt, fill: wada-sienna, stroke: none),
        rect(width: 100%, height: 4pt, fill: wada-peach, stroke: none),
        rect(width: 100%, height: 4pt, fill: wada-turquoise, stroke: none))
    ]
  ]

  callout("How to use this guide", c-tip)[
    + *Read one section*, including every diagram and case box. Say out loud *why* each grouping or arrow is the way it is.
    + *Close the guide and do the ✎ Self-test* on paper. The exam rewards _justifying_ a design, so practise writing the reason, not just the answer.
    + *Check the answer key* at the back. Re-read only what you got wrong.
    + *Come back tomorrow* and redo the self-tests without reading first. Spacing out your practice beats re-reading.
    + Use the *Summary sheet* as a last look before the exam, then drill the matching tab in the trainer.
  ]

  if intro != none { intro }

  block(above: 14pt)[
    #show outline.entry.where(level: 1): set text(font: sans, weight: "bold")
    #outline(title: text(font: sans, size: 13pt)[Contents], depth: 2, indent: 1.2em)
  ]
  pagebreak()

  body
  answer-key()
}
