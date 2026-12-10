# Contributing

Thanks for helping. This kit is two things that share one structure:

- **Study guides**, written in [Typst](https://typst.app) (`guides/src/*.typ`), compiled to PDFs in `guides/`. Every diagram is drawn in Typst with [CeTZ](https://typst.app/universe/package/cetz) (`guides/src/diagrams.typ`).
- **The trainer**, a single HTML page (`trainer/index.html`) with its logic in `trainer/engine.js` and its questions in plain-data bank files (`trainer/banks/*.js`), one file per tab.

Two ground rules for content:

1. **Original questions only.** Write new questions in the *style* of the course's exam. Don't copy lecture slides, lab handouts or project briefs word for word, and don't reuse their scenarios.
2. **Hypothetical scenarios.** Every case (bike share, clinic booking, concert tickets …) is invented practice material. Don't use real companies as case subjects.

## Quick fixes

Typos, wrong facts and broken links: edit the file and open a pull request. For a guide, edit the `.typ` source in `guides/src/` (not the PDF) and rebuild it. For the trainer, edit the bank file and run `node scripts/check-banks.mjs`.

## Adding a study guide

### 1. Create the source file

Name it `guides/src/NN-topic.typ`, where `NN` continues the numbering:

```typst
#import "template.typ": *
#import "diagrams.typ": *

#show: guide.with(
  title: "Topic",
  subtitle: "What this guide covers, in one line",
  accent: c-evt,               // c-req, c-evt, c-beh, c-bnd, c-arc or c-exam
  exam: "Q1",                  // which exam questions it feeds
  intro: [One short paragraph linking the topic to the exam.],
)

= First section

#key[The one idea to remember from this section.]
#trap[The mistake people actually make.]
#tip[Advice for the exam.]
#remember[Something worth memorizing word for word.]
#lecture("Lecture 7")[What the lecture said, in your own words.]

#tradeoff[What the choice buys.][What it costs.]
#compare[A weak answer.][A strong answer.]

#selftest[
  #q[A question.][Its answer: collected into the answer key automatically.]
]
```

### 2. What the template gives you

| Function | Use it for |
|---|---|
| `key`, `trap`, `tip`, `remember` | The four callout boxes |
| `lecture(title)[…]` | What a lecture or lab showed |
| `case(title)[…]`, `model[…]` | A scenario box and a model answer (dashed box) |
| `tradeoff[buys][costs]` | The "what it buys / what it costs" pair |
| `compare[weak][strong]` | ✗ Weak / ✓ Strong answer comparison |
| `adr(title:, status:, ctx:, options:, decision:, consequences:, compliance:, notes:)` | An architecture decision record |
| `contract(name:, reads:, writes:, states:, rules:, failures:, boundary:)` | A component contract (Lecture 7) |
| `flow(…)`, `cards(…)` | A row of steps with arrows; a row of labelled cards |
| `selftest[ #q[question][answer] … ]` | A self-test; answers go to the answer key at the back |
| `summary[…]` | The one-page summary sheet |

### 3. Diagrams

`diagrams.typ` draws every diagram in the same visual language as the trainer: **solid Burnt Sienna = synchronous** (the sender waits), **dashed Turquoise = asynchronous** (the sender moves on), **Peach Red = failure path**.

```typst
// sequence / message flow. kind: "sync" | "async" | "reply" | "fail"
#msgflow(("App", "Booking", "Calendar"),
  (("App", "Booking", "BookSlot", "sync"),
   ("Booking", "Calendar", "ReserveSlot", "sync"),
   ("Booking", "App", "APPOINTMENT_BOOKED", "async")))

// an event bus history: (publisher, event, subscribers [, "fail"])
#busflow((("Rental", "RIDE_REQUESTED", ("Payment", "Dock")),
          ("Payment", "DEPOSIT_HELD", ("Dock",)),
          ("Dock", "BIKE_RELEASED", ())))

// a lifecycle: states are (name, x, y); transitions (from, to, label, "ok" | "fail" | "back")
#statemachine((("Held", 0, 0), ("Paid", 3.4, 0), ("Released", 3.4, -1.6)),
  (("Held", "Paid", "PaymentTaken", "ok"), ("Held", "Released", "HoldExpired", "fail")),
  initial: "Held", final: ("Released",))

// components: (name, owns, x, y, physical?) and links (from, to, label, kind)
#components((("Menu", "menus, prices", 0, 0, false), ("Orders", "orders", 4.4, 0, true)),
  (("Orders", "Menu", "getPrice()", "sync"),))

// the Lecture 6 pipeline with one step lit
#pipeline(3)
```

Leave room for labels: about 3.2 units between states and 4.2 between component centres.

### 4. Build it

```bash
./scripts/build-guides.sh NN-topic
```

Check the PDF for overlapping diagram labels, squeezed table columns (give text-heavy columns `fr` widths) and boxes split across pages.

### 5. Link it

Add a row to the **Study guides** table in `README.md` with the page count and the number of self-test questions (`grep -c '#q\[' guides/src/NN-topic.typ`), and add it to the relevant bank's `guides` list so the trainer links to it.

## Writing style for guides

- Short sentences, plain words, active voice. Bold the words a grader looks for.
- Lead with what a student must *do* on the exam (trace, componentize, justify), not with definitions.
- Every claim about a design comes with its **why**: data, change, lifecycle, characteristic or cost.
- Every section ends with a self-test or feeds one.

## Adding trainer questions

Each tab's questions live in one file in `trainer/banks/`. The file calls `SDA.addBank(id, data)`, where `data` holds the tab's settings and one array per level:

```js
SDA.addBank("events", {
  tab: "Events",                         // tab label
  short: "L4 · L7 · Labs 2–4",           // tab subtitle
  title: "…", blurb: "…", intro: "…",    // intro is optional HTML shown on the tab's home page
  formatTitle: "Exam question 1",
  format: [["Given", "…"], …],           // the format card on the tab's home page
  guides: [["02-events-and-microservices", "Events & microservices"], …],
  topics: [["bus", "Event bus & subscriptions"], …],
  scenarios: { key: { title: "…", html: "…" } },    // reusable briefs (optional)
  recipes: { trace: [{ title: "…", steps: ["…"] }] }, // collapsible tips per level (optional)
  lensLabels: ["What it buys", "What it costs"],      // optional: rename the Decide lenses
  mcq: [], spot: [], trace: [], life: [], group: [], decide: [], explain: [], case: [], mock: [],
});
```

A level with no items is hidden, and levels are numbered in order of what's present.

### Shared fields

| Field | Meaning |
|---|---|
| `id` | Unique across all banks: `fi-`, `ev-`, `co-` or `ar-` plus a number |
| `topic` | Topic key or array of keys |
| `ref` | Guide section: `REQ §3`, `EVT §9`, `BEH §4`, `BND §1`, `ARC §5` or `EX §4` |
| `scn` | Optional key into `scenarios`: shows the brief above the question |

HTML is allowed in question text, options and model answers. Name events as past-tense facts (`PAYMENT_CAPTURED`, `CopyReturned`), never as commands; the checker rejects `PLACE_ORDER`.

## Question formats

### `mcq` (multiple choice)

```js
{ id: "ev-m1", topic: "sync", ref: "EVT §6",
  q: "Question", opts: ["A", "B", "C", "D"], a: 0,
  why: "Why A is right and the others aren't" }
```

### `spot` (diagnose a design)

```js
{ id: "ev-s1", topic: ["data"], ref: "EVT §2",
  scenario: "<p>The design</p>",
  items: [{ t: "A claim", bad: true, why: "Why it's a real problem" },
          { t: "A red herring", bad: false, why: "Why it isn't" }, …],   // 4 or more
  takeaway: "One line to remember" }
```

### `trace` (follow events)

A bus item lists each service's subscriptions; the trainer **runs the bus** (first in, first out, delivered in `services` order) to work out the answers, so you only write the data and the explanations.

```js
{ id: "ev-t1", topic: "bus", ref: "EVT §10", mode: "bus",
  title: "…", scenario: "<p>…</p>", q: "…",
  services: ["Rental", "Payment", "Dock", "Notify"],
  start: { by: "Rental", event: "RIDE_REQUESTED" },
  on: { Payment: { RIDE_REQUESTED: { pub: ["DEPOSIT_HELD"], does: "Holds a deposit" } }, … },
  failOn: { Payment: { RIDE_REQUESTED: { pub: ["DEPOSIT_DECLINED"], does: "Card declined" } } }, // the failure path
  tasks: [
    { type: "who", event: "RIDE_REQUESTED", why: "…" },                       // who receives it?
    { type: "outcome", variant: "fail", ask: "events", why: "…" },            // or ask: "services"
    { type: "repair", q: "…", service: "Dock", from: "RIDE_REQUESTED",
      options: ["RIDE_REQUESTED", "DEPOSIT_HELD", "DEPOSIT_DECLINED"], answer: "DEPOSIT_HELD",
      mustAct: [{ variant: "happy", service: "Dock" }], mustNotAct: [{ variant: "fail", service: "Dock" }],
      why: "…" },
  ] }
```

For a `repair` task, the checker re-runs the bus with each option and requires **exactly one** to satisfy `mustAct`, `mustNotAct`, `mustPublish` and `mustNotPublish`: the `answer`.

A flow item (`mode: "flow"`) draws a sequence diagram from `arrows: [{ from, to, msg, kind: "sync" | "async", why }]` and asks the student to label each arrow with a `{ type: "label", why }` task.

### `life` (allowed or forbidden)

```js
{ id: "ev-l1", topic: "life", ref: "BEH §5", title: "…", scenario: "<p>…</p>",
  states: ["Requested", "Ready", "Collected", "Expired"], initial: "Requested",
  layout: { Requested: [0, 0], Ready: [1, 0], Collected: [2, 0], Expired: [1, 1] },  // optional grid
  transitions: [{ from: "Requested", ev: "CopyReturned", to: "Ready" },
                { from: "Ready", ev: "PickupWindowClosed", to: "Expired", fail: true }, …],
  candidates: [{ from: "Requested", ev: "PickedUp", to: "Collected", why: "Not drawn: …" }, …], // 4 or more
  atomic: { q: "What must change in the same transaction?", opts: [4 options], a: 0, why: "…" } }  // optional
```

A candidate is allowed only if it is exactly a drawn transition.

### `group` (componentize with evidence)

Each responsibility carries its evidence. The trainer runs the 3-Question Test (different `timing`, `actor`, `driver`?) on every component the student names, overrules a SPLIT signal when the component has one `life` (lifecycle) and one `cg` (consistency group), and flags a lifecycle, consistency group or `data` spread over several components, and any two components that should merge.

```js
const R = (k, t, data, actor, timing, driver, life, cg) => ({ k, t, data, actor, timing, driver, life, cg });

{ id: "co-g1", topic: ["grouping", "test3"], ref: "BND §3", title: "…", scenario: "<p>…</p>",
  bounds: [3, 5],                                            // how many components the case calls for
  resp: [R("book", "Book a class seat", "booking", "member", "before_class", "class_policy", "booking", "booking"), …],
  start: { book: "Members", … },                             // a flawed first draft (must not be clean)
  model: { book: "Bookings", … },                            // must pass every check
  modelWhy: { Bookings: "Owns booking data …", … },
  tradeoff: { q: "…", marks: 3, points: [P(…), …], model: "…" } }
```

### `decide` (choose, then see what it buys and costs)

```js
{ id: "ev-d1", topic: "coord", ref: "EVT §7", scenario: "<p>…</p>", q: "…",
  opts: [{ t: "Option", v: "best", buys: "…", costs: "…" },
         { t: "Option", v: "ok", buys: "…", costs: "…" },
         { t: "Option", v: "weak", buys: "…", costs: "…" }],   // 3–4 options, exactly one best
  why: "…" }
```

### `explain` (short answer)

```js
const P = (t, kw, min) => ({ t, kw, min: min || 1 });

{ id: "ev-e1", topic: "saga", ref: "EVT §4", marks: 3, q: "…",
  points: [P("What a grader looks for", ["compensat", "undo"]), P(…), P(…)],
  model: "…" }
```

A point is "spotted" when at least `min` of its keyword regexes match the answer (case-insensitive). `marks` must equal the number of points, and **the model answer must trigger every point**; the checker enforces both. Mocks draw short answers with `marks` ≤ the mock's `maxShort` (default 3).

### `case` (templated, multi-part)

```js
{ id: "fi-c1", topic: ["q1"], ref: "EX §5", kind: "q1",          // "q1" (event case) or "q23" (componentize)
  title: "…", scenario: "<p>…</p>", q: "…",
  bus: { services, start, on, failOn },                           // optional diagrams, drawn above the parts
  flow: { services, arrows },
  life: { states, initial, transitions, layout },
  parts: [{ q: "…", marks: 3, template: "Pattern: … · Steps that run: … · Why: …",
            points: [P(…), …], model: "…" }, …] }
```

Each part follows the `explain` rules. The `template` is the answer box the exam gives you.

### `mock` (timed paper)

```js
{ id: "fi-mock-a", title: "Mock exam A", minutes: 90, maxShort: 3,
  note: "One line shown on the cover",
  draw: { kind: { q1: 1, q23: 2 } } }          // or draw: { mcq: 10, explain: 4, case: 1 }
```

Each sitting draws a fresh paper from the bank. The draw can't ask for more items than the bank holds.

## Testing

```bash
node scripts/test-engine.mjs      # the bus simulator, lifecycle and group checker
node scripts/check-banks.mjs      # every rule above, for every bank
node scripts/selftest.mjs         # every route in headless Chromium, light and dark, desktop and phone
```

`check-banks.mjs --bank events.js` checks one file, and `--against <dir>` fails on text that matches another trainer's banks. `selftest.mjs` needs Playwright (`npm i -D playwright`). In the browser, opening `trainer/index.html?selftest` (or `__selfTest()` in the console) runs the same bank checks.

## Adding a tab

1. Create `trainer/banks/newtab.js` calling `SDA.addBank("newtab", {…})`.
2. Add `<script src="banks/newtab.js"></script>` in `trainer/index.html`, next to the other banks.
3. Add `"newtab"` to `SDA.order` in `trainer/index.html`.
4. Run the checker, and add the tab to the README's trainer table.

## Checklist before you open a pull request

- [ ] Guides rebuilt (`./scripts/build-guides.sh`) and checked for layout problems
- [ ] `node scripts/test-engine.mjs` and `node scripts/check-banks.mjs` pass
- [ ] New questions are original, and scenarios are hypothetical
- [ ] README tables updated (page counts, self-test counts, item counts)
