# System Design & Architecture: Study Kit

Free, student-made study material for **SYS310 System Design and Architecture**:

- **Printable study guides**: one PDF per topic, with diagrams, self-tests and an answer key, ending with a **final-exam playbook**: the format, answer templates, and two fully worked cases.
- **An interactive trainer** that runs in your browser and drills the three exam skills: **read an event flow**, **componentize a situation**, and **justify every boundary** with evidence.

<p align="center">
  <a href="https://zacharyfarbman.github.io/system-design-and-architecture/trainer/"><b>▶&nbsp; Open the Trainer</b></a>
  &nbsp;·&nbsp;
  <a href="#study-guides"><b>📄&nbsp; Download the study guides</b></a>
</p>

<p align="center">
  <a href="https://zacharyfarbman.github.io/system-design-and-architecture/trainer/"><img src="docs/images/trainer-home.png" alt="The trainer's home page: the exam format card and one tab per bank" width="820"></a>
</p>

> [!NOTE]
> This is an unofficial, student-made resource. It is not affiliated with or endorsed by any school or instructor. Every case in the guides and the trainer is **hypothetical practice material**. Always check against your own course materials and announcements.

---

## Contents

- [What's inside](#whats-inside)
- [The exam, and how this kit trains for it](#the-exam-and-how-this-kit-trains-for-it)
- [Study guides](#study-guides)
- [The Trainer](#the-trainer)
- [Repository layout](#repository-layout)
- [Building the guides yourself](#building-the-guides-yourself)
- [Contributing](#contributing)
- [License](#license)

## What's inside

| | What it is | Best for |
|---|---|---|
| 📄 **[Study guides](#study-guides)** | Typst-built PDFs: concise notes, sequence diagrams, event-bus traces, state machines and component maps, "what it buys / what it costs" boxes, weak-vs-strong answers, and a self-test after every section | Learning a topic, and the night-before review |
| 🧪 **[Trainer](https://zacharyfarbman.github.io/system-design-and-architecture/trainer/)** | A single-page web app with four tabs (**Final**, **Events**, **Components**, **Architecture**) and 214 practice items. It runs event buses to check your traces, checks your component groupings against the evidence, and draws every mock exam fresh | Turning "I know the terms" into "I can design it and say why" |

## The exam, and how this kit trains for it

The final has **three questions**, each answered in a short template:

1. **An event-driven / microservices case with diagrams.** Read the flow, find the problem, and justify the fix.
2. **and 3. A situation, like the course project.** List the responsibilities, group them into components, and say **why**. Most of the marks are for the why.

Every answer in this kit uses the same **five why moves**:

| Move | The question it answers |
|---|---|
| **Data** | Who owns and writes this data? |
| **Change** | What changes this, and does the change stay local? |
| **Lifecycle** | Which states must move together? |
| **Characteristic** | Which measurable quality does it serve? |
| **Cost** | What does the choice cost: coupling, latency, more contracts, eventual consistency? |

How to study with it:

1. **Read a guide section**, then close it and do its ✎ Self-test on paper.
2. **Practise open book** in the trainer: Recognize, Diagnose, Trace and Lifecycle. Each question names the guide section that covers it (for example `EVT §10` or `BND §1`).
3. **Group and Decide**: componentize a situation until the evidence stops complaining, and see what every design buys and costs.
4. **Write it out**: Explain, Case study and the mock exams are closed book. Fill the answer template, then mark yourself against a grader's key points.
5. **Sit a mock exam** in the Final tab: one event case and two componentize cases, 90 minutes.

Suggested order the day before: **guide 6** (the playbook) → the **Final** tab → guides **2–4** for whatever comes up weak.

## Study guides

Click a guide to read or download the PDF.

| # | Guide | Covers | Pages | Self-test Qs |
|:-:|---|---|:-:|:-:|
| 1 | 🟫 **[Requirements to Components](guides/01-requirements-to-components.pdf)** | Lecture 6: the five-step pipeline, need → requirement → characteristic → tactic → technology, measurable requirements, the -ilities, the three lenses, grouping by data and change, boundaries and granularity, story ownership, ADRs | 17 | 27 |
| 2 | 🟩 **[Events & Microservices](guides/02-events-and-microservices.pdf)** | Lecture 4 and Labs 2–4: owning data, API composition vs CQRS, sagas and compensation, sync vs async, event vs command, choreography vs orchestration, the event bus and subscription bugs, the gateway, partial failure | 25 | 26 |
| 3 | 🟦 **[Events to Components](guides/03-events-to-components.pdf)** | Lecture 7: message-flow diagrams and the coupling they imply, state machines with guards and failure paths, the consistency boundary, the component contract | 20 | 31 |
| 4 | 🟧 **[Boundary Refactoring](guides/04-boundary-refactoring.pdf)** | Lab 5's 3-Question Test, signal vs verdict, KEEP / SPLIT / MERGE, lifecycle and consistency evidence, one writer per data, bounded contexts, worked examples | 19 | 22 |
| 5 | ⬛ **[Choosing, Validating, Evolving](guides/05-choosing-validating-evolving.pdf)** | Lecture 8: least-worst trade-offs, decision criteria, fitness functions, hybrids and the mixology matrix, the Strangler, layered and MVC placement | 20 | 31 |
| 6 | 🟥 **[Final Exam Playbook](guides/06-final-exam-playbook.pdf)** | The three-question format, the five why moves, answer templates, a worked event case and a worked componentize case with weak vs strong answers, the traps, and a short reference for Lectures 1–3, 9 and 10 | 17 | 11 |

<p align="center">
  <img src="docs/images/guide-page.png" alt="A page from the Final Exam Playbook: a worked event case with an event-bus diagram before and after the fix, and a weak vs strong answer" width="560">
</p>

Every guide has:

- **Key idea**, **Common trap**, **Exam tip** and **Memorize this** boxes
- Diagrams drawn in one visual language: **solid = synchronous**, **dashed = asynchronous**, **red = failure path**
- **What it buys / What it costs** boxes, ADRs, contracts and **✗ Weak / ✓ Strong** answer comparisons
- A **✎ Self-test** after each section, with every answer collected in an **answer key** at the back

## The Trainer

**[Open it here →](https://zacharyfarbman.github.io/system-design-and-architecture/trainer/)** It needs no install and no account, and it works on a laptop or a phone.

Each tab climbs the same ladder of levels and keeps its own progress:

| Level | What you do | Final | Events | Components | Architecture |
|---|---|:-:|:-:|:-:|:-:|
| **Recognize** | Multiple choice, each with an explanation and a guide reference | – | 31 | 39 | 25 |
| **Diagnose** | A design and a list of claims: tick the real problems, skip the red herrings | – | 5 | 6 | 4 |
| **Trace** | Follow events through a bus or a message flow; fix the subscription bug; label sync vs async | – | 10 | – | – |
| **Lifecycle** | Judge requested state changes against a state machine; find what must change together | – | 5 | 4 | – |
| **Group** | Name components for each responsibility until the 3-Question Test and merge checks pass, then defend it | – | – | 6 | – |
| **Decide** | Choose a design; every option shows what it buys and what it costs | – | 6 | 8 | 8 |
| **Explain** | Short answers, marked against a grader's key points | – | 12 | 15 | 10 |
| **Case study** | The exam's style: a situation with templated parts, marked part by part | 10 | 3 | 4 | 3 |
| **Mock exam** | A timed paper drawn fresh from the bank every sitting | 2 | 1 | 1 | 1 |

<p align="center">
  <img src="docs/images/trainer-trace.png" alt="The Trace level: an event bus with each service's subscriptions, three tasks, and the bus run step by step after checking" width="720">
</p>

- **Trace** shows each service's subscriptions. You say who receives an event, what gets published on the failure path, and which subscription fixes the bug. The trainer then **runs the bus** and shows every delivery.
- **Lifecycle** draws a state machine. You judge each requested change: a transition that isn't drawn is forbidden.
- **Group** gives every responsibility its evidence (data, users, timing, change drivers, lifecycle, consistency). You name the components; the trainer runs the **3-Question Test** and the merge checks until your grouping is clean, then asks you to defend it.
- **Your progress saves automatically** in your own browser (`localStorage`). Nothing is uploaded.
- **Peeking is allowed**, but it turns a question yellow instead of green.
- **Light and dark mode** follow your system setting, with a toggle in the top bar.

<details>
<summary><b>Other ways to open the trainer</b></summary>

- **Without GitHub Pages:** [open it through raw.githack](https://raw.githack.com/zacharyfarbman/system-design-and-architecture/main/trainer/index.html), which serves files straight from this repo.
- **Offline:** download or clone the repo and double-click `trainer/index.html`. Keep `engine.js` and the `banks/` folder next to `index.html`.

</details>

## Repository layout

```text
system-design-and-architecture/
├── guides/
│   ├── 01-requirements-to-components.pdf  ← ready-to-read PDFs
│   ├── …
│   ├── 06-final-exam-playbook.pdf
│   └── src/                               ← Typst sources (edit these, then rebuild)
│       ├── template.typ                   ← shared layout: callouts, ADRs, contracts, self-tests, answer key
│       ├── diagrams.typ                   ← CeTZ diagrams: message flows, event buses, state machines, components
│       └── 01-….typ … 06-….typ
├── trainer/
│   ├── index.html                         ← the trainer app (tabs, levels, diagrams, marking, mock exams)
│   ├── engine.js                          ← pure logic: bus simulator, lifecycle rules, group checker, bank validator
│   └── banks/                             ← one question bank per tab: plain data, easy to extend
│       ├── final.js  events.js  components.js  architecture.js
├── scripts/
│   ├── build-guides.sh                    ← compiles every guide to guides/*.pdf
│   ├── test-engine.mjs                    ← tests for engine.js
│   ├── check-banks.mjs                    ← validates the question banks
│   └── selftest.mjs                       ← opens every trainer route in headless Chromium
├── docs/images/                           ← screenshots used in this README
├── CONTRIBUTING.md                        ← how to add guides, diagrams and questions
└── LICENSE
```

## Building the guides yourself

The guides are written in [Typst](https://typst.app) (0.13 or newer), with diagrams drawn by the [CeTZ](https://typst.app/universe/package/cetz) package, which Typst downloads on first build.

```bash
# 1. Install Typst (once)
brew install typst                 # macOS
winget install --id Typst.Typst    # Windows
# Linux and other options: https://typst.app/open-source/#download

# 2. Build every guide into guides/*.pdf
./scripts/build-guides.sh

# ...or just one
./scripts/build-guides.sh 06-final-exam-playbook
```

## Contributing

Corrections, new questions and new guides are welcome:

- **New trainer questions:** add entries to the tab's file in `trainer/banks/`, then run `node scripts/check-banks.mjs`.
- **New study guide:** add `guides/src/07-topic.typ`, run the build script, and add a row to the [Study guides](#study-guides) table.

[CONTRIBUTING.md](CONTRIBUTING.md) has step-by-step instructions, every diagram helper, and the format for every question type.

The guides and the trainer share one palette: Sanzo Wada's *A Dictionary of Color Combinations* no. 285, **Light Brown Drab**, **Burnt Sienna**, **Peach Red** and **Turquoise Green**.

## License

[MIT](LICENSE). You're free to use, copy, adapt and share everything here, including the guides and questions, as long as you keep the copyright notice.

<sub>Guides typeset with <a href="https://typst.app">Typst</a> and CeTZ. The trainer's fonts are IBM Plex and Barlow Condensed, loaded from Google Fonts. Written with help from Claude (Anthropic).</sub>
