#import "template.typ": *
#import "diagrams.typ": *

#show: guide.with(
  title: "Choosing, Validating, Evolving",
  subtitle: "Least-worst styles, decision criteria, bounded contexts, fitness functions, deliberate hybrids, the Strangler, and Layered + MVC placement (L8, with L2 and L5)",
  accent: c-arc,
  exam: "Q2 · Q3",
  intro: callout("What the exam asks for", c-key)[
    Questions 2 and 3 hand you a situation and ask how you would componentize it *and why*. After the components, the next marks sit here: *which style* you put them in, *what that choice costs*, *how you would prove it keeps holding* (a fitness function), and *how it would change* (a deliberate hybrid or a Strangler migration). L8 runs in three stages, *Choose → Validate → Evolve*, and every stage is the same move: name the trade-off out loud.
  ],
)

#set table(inset: (x: 6pt, y: 4.5pt))
#show table: set text(size: 9pt)

= No best style: least-worst trade-offs

There is no best architecture. Every style buys some characteristics by giving up others, so the honest goal is the *least-worst set of trade-offs for this context*. "It depends" is the correct start of an answer, as long as you then say *what* it depends on.

#key[
  *Choosing a style means ranking characteristics, not picking a winner.* Ask "which matters more here: consistency or elasticity? speed to ship or independent scaling?" and decide on purpose. The style you can *defend from the drivers* is the right one; the justification earns the marks, not the name of the style.
]

=== Two families, two bargains

#block(breakable: false, tradeoff(
  left-label: "Monolithic styles buy",
  right-label: "Distributed styles buy",
  [*Speed and simplicity now.* One build, one process, in-memory calls, one database with ACID transactions. Easy to test, deploy and reason about. The bill: it scales as one lump and gets unwieldy as it grows.],
  [*Scale and flexibility later.* Deploy and scale parts on their own, isolate faults, let teams move independently. The bill: network latency and failure, no cross-service ACID (sagas instead), and far more to operate and debug.],
))

=== The styles side by side

Ratings are relative tendencies, not laws. Read each row as "what this style is naturally good at and what it naturally costs".

#{
  set text(size: 9pt)
  table(
    columns: (1.4fr, 1fr, 1fr, 1fr, 1fr, 1fr, 1fr),
    table.header[Style][Simplicity, low cost][Consistency][Scalability][Independent deploy][Fault isolation][Testability],
    [*Layered monolith*], [High], [Strong], [Low], [Low], [Low], [Medium],
    [*Modular monolith*], [High], [Strong], [Low--Med], [Low], [Low], [Med--High],
    [*Microkernel*], [High], [Strong], [Medium], [Med--High], [Low], [High],
    [*Pipeline*], [High], [Strong], [Low--Avg], [Low], [Low], [Med--High],
    [*Microservices*], [Low], [Eventual], [High], [High], [High], [Mixed\*],
    [*Event-driven*], [Low--Med], [Eventual], [High], [High], [High], [Low],
  )
  v(-6pt)
  text(size: 8pt, fill: c-muted)[\*Each small service is easy to test alone; flows across services are hard. Monoliths are "strong" because one database gives ACID transactions; distributed styles are "eventual" because there is no ACID across services (sagas instead).]
}

#{
  set text(size: 9pt)
  table(
    columns: (auto, 1fr, 1fr),
    table.header[Style][Reach for it when][The bill you accept],
    [*Microkernel, pipeline*], [A stable core plus swappable plug-ins; or data flowing through transform steps (an import job).], [Still one deployment; a pipeline stalls when one filter is slow.],
    [*Layered monolith*], [Small or medium app, low budget, teams split by skill, final style not yet known.], [Whole app redeploys and scales together; layers erode into a sinkhole if not policed.],
    [*Modular monolith*], [You want clear domain boundaries (one module per bounded context) but cannot afford a network yet.], [Still one deployable and one runtime; module rules must be enforced by a check, or they decay.],
    [*Microservices*], [Parts scale very differently, teams need to ship independently, faults must stay local.], [Network hops, sagas and compensation, distributed reads (composition or CQRS), heavy operations.],
    [*Event-driven*], [Producers must not wait for consumers; many parts react to one fact; load arrives in bursts.], [Eventual consistency, harder testing and debugging, less visible end-to-end flow, durable queues needed.],
  )
}

#compare(
  [We chose microservices because it is the modern, scalable standard.],
  [Our top characteristic is data integrity and we have four developers, so a modular monolith with one database beats microservices for us. We give up per-part scaling; we buy ACID bookings and a design we can ship this term.],
)

#trap[
  Three ways to lose the marks: (1) calling any style "the best" without naming what it costs; (2) naming a technology ("use a message broker") as if it were the decision; (3) redesigning the whole system to fix one hot spot. The strong answer adds one targeted pattern where it hurts and names the trade-off.
]

#selftest[
  #q[Finish the sentence the way L8 does: "There is no best architecture, only …"][… the least-worst collection of trade-offs for the context (its prioritized characteristics). You pick on purpose and record why.]
  #q[Name what a monolithic style buys and one thing it costs, then the same for a distributed style.][Monolithic buys simplicity and strong consistency now (one build, one database, in-memory calls); it costs per-part scaling and gets unwieldy as it grows. Distributed buys independent scaling, deployment and fault isolation; it costs network latency and failure, eventual consistency (no cross-service ACID) and operational complexity.]
  #q[Why is "microservices, because it scales" a weak justification?][It names a benefit without the driver that needs it or the cost being accepted. A strong answer ties the style to the top-ranked characteristic and names what is given up (e.g. consistency, operational load).]
]

= Decision criteria

Choosing a style is *not* a fresh analysis. You already have the inputs from L6 and L7: the domain and its drivers, the *ranked* characteristics (explicit and implicit), the trade-offs the business will accept, and components with their consistency boundaries. The move is to read that work and let it point at a style.

#remember[
  *Top-ranked characteristic → the style that serves it best → the cost you accept → record it in an ADR.* Need elastic scale for one part? Lean distributed or event-driven *for that part*. Need speed to market and strong consistency? Lean modular monolith.
]

=== The checklist

Run a candidate style past each criterion. If you can answer all ten, you can defend the choice.

#cards(
  cols: 5,
  ([Domain knowledge], [Core processes and constraints?]),
  ([Characteristics], [Which qualities matter most?]),
  ([Data architecture], [How is data stored, accessed, shared?]),
  ([Business drivers], [Cost, speed, user experience, reach?]),
  ([Team skills], [Which styles is the team fluent in?]),
  ([Technology landscape], [What is available or mandated?]),
  ([Org strategy], [Growth, new regions, pivots?]),
  ([Trade-offs], [What is negotiable, what is not?]),
  ([Industry trends], [An emerging style with a clear win *for a ranked driver*?]),
  ([Feedback, iteration], [How will the design evolve and be checked?]),
  color: c-arc,
)

Feedback and iteration is *on the checklist* because the choice is never final: that is why L8 continues into Validate and Evolve.

=== Four questions before you choose

(1) Which *three characteristics* matter most? (2) Which of them *conflict*? That conflict is your central trade-off. (3) Which *part* has different needs (load, privacy, timing) from the rest? (4) How will you *know in a year* that the choice still holds? That answer is a fitness function.

#case("Campus bike share")[
  300 bikes, 40 docks. A bike must *never* be assigned to two riders at once. Every dock reports its status every 10 s (thousands of messages a minute). Four developers, one term to launch.

  + *Top three:* data integrity (one rider per bike), scalability of dock telemetry intake, time to market.
  + *Conflict:* integrity pulls toward one database and one transaction; telemetry volume pulls toward a separately scaling intake. Four developers pull away from anything with many deployables.
  + *Odd part:* dock telemetry. Its load and timing are nothing like rentals.
  + *Proof:* a nightly report finds zero bikes with two open rentals; telemetry lag stays under 15 s.
]

#adr(
  title: "001 Base style for bike share",
  ctx: [Integrity of rentals ranked first; dock telemetry is 50× the volume of rentals; four developers; one term to ship.],
  options: [(a) Layered monolith only: rejected, telemetry bursts would slow unlock requests. (b) Microservices: rejected, four developers cannot run and debug many services and sagas this term. (c) Modular monolith plus an event-driven intake for telemetry: chosen.],
  decision: [Modular monolith (modules Rentals, Fleet, Riders, Reporting) on one database. Docks publish `DOCK_STATUS_REPORTED` to a queue; a separate intake consumer updates dock state.],
  consequences: [+ Rentals stay in one ACID transaction. + Telemetry bursts queue up instead of blocking unlocks. − Rentals and Riders still scale and deploy together. − Dock status on the map can lag a few seconds; one broker to run.],
  compliance: [FF: nightly zero double-assigned bikes; FF: telemetry lag p95 < 15 s; CI rule that only Rentals writes the rentals table.],
  notes: [Revisit if a second city triples riders.],
)

#selftest[
  #q[Name five of the ten decision criteria.][Any five: domain knowledge, architecture characteristics, data architecture, business drivers, team skills, technology landscape, organizational strategy, trade-offs, industry trends, feedback and iteration.]
  #q[Why does "feedback and iteration" belong on a checklist for choosing a style?][Because the choice is never final; you must plan how the design will be checked (fitness functions) and evolved as needs change.]
  #q[In the bike-share case, which two characteristics conflict, and what does each pull toward?][Data integrity (no double-assigned bike) pulls toward one database and one transaction (monolith); scalability of dock telemetry pulls toward a separately scaling, distributed intake.]
]

= Bounded contexts

One idea from Domain-Driven Design pays off at once: *the same word means different things in different parts of the business*, and each meaning is a natural component boundary. A *bounded context* is the area inside which one model of a word is consistent.

#case("A public library: what is a \"Book\"?")[
  #table(
    columns: (1fr, 1fr, 1fr),
    table.header[Catalogue][Circulation][Acquisitions],
    [A *title*: ISBN, author, subjects, summary. One record for all copies.], [A *physical copy*: barcode, shelf, due date, holds queue, condition.], [A *purchase*: vendor, price, budget line, order status.],
    [Cares: "Can a patron find it?"], [Cares: "Who has it, and when is it back?"], [Cares: "Did we pay for it, and from which fund?"],
  )
  Same building, same word, three different sets of data and rules. Three bounded contexts, three candidate components.
]

#align(center, components(
  (
    ("Catalogue", "titles, subjects", 0, 0, true),
    ("Circulation", "copies, loans, holds", 5.4, 0, true),
    ("Acquisitions", "orders, vendors, budget", 10.8, 0, true),
  ),
  (
    ("Acquisitions", "Circulation", "COPY_RECEIVED", "async"),
    ("Circulation", "Catalogue", "getTitle(isbn)", "sync"),
  ),
  w: 3.0,
))

The arrows are the *context map*: how the contexts relate. Circulation asks Catalogue for title details by ISBN (a shared ID, not a shared table). When Acquisitions receives a delivery it publishes `COPY_RECEIVED`, and Circulation creates the copy in its own model. Each context keeps its own data, synchronized by IDs and events.

#key[
  *Two meanings = two models = two candidate components.* A bounded context is a consistency boundary: the same idea as L6's "group by data" and L7's lifecycle. In Lab 5 terms, a word that means different things in two places is evidence for a SPLIT.
]

#trap[
  *Forcing one shared model.* A single `Book` table with ISBN, barcode, due date, vendor and price columns, edited by all three areas, is how a monolith turns into a Big Ball of Mud: every change to circulation rules risks breaking purchasing, and nobody owns the record.
]

#tip[
  In a Q2/Q3 answer, bounded-context evidence is a strong "why" for a split. Write it as: "*Book* means a title in Catalogue but a physical copy in Circulation; they have different data (ISBN vs barcode) and different rules (search vs due dates), so they are separate components linked by ISBN."
]

#selftest[
  #q[Define a bounded context in one sentence.][A part of the domain inside which one model of a term (its data and rules) is consistent; the same term can mean something different in another context.]
  #q[At a gym, "Member" appears in Billing and in Class Booking. Give two pieces of data each context cares about, and say what that suggests.][Billing: payment plan, card on file, arrears. Class Booking: bookings, waitlist position, no-show strikes. Different data and rules, so they are two bounded contexts and two candidate components, linked by a member ID.]
  #q[Why is one shared model for a word used by three areas risky?][Every area edits the same record for different reasons, so changes ripple, nobody owns the data, and the design decays into a Big Ball of Mud.]
]

= Architecture vitality and structural decay

The design you ship today is not the design you will have in three years. Validation asks two different questions, and it must ask them *continuously*.

#block(breakable: false, tradeoff(
  left-label: "Architecture vitality",
  right-label: "Structural decay",
  [*Is the architecture we chose years ago still viable today*, given how the business and technology have changed? A "yes" is never permanent: the drivers it was chosen for can move.],
  [*Do day-to-day changes quietly erode the characteristics we cared about?* Nobody decides to decay; each shortcut looks harmless, and they accumulate.],
))

#table(
  columns: (auto, 1fr, 1fr),
  table.header[][Warning sign][What is eroding],
  table.cell(rowspan: 4)[*Decay*], [Module A imports B and B imports A (a dependency cycle).], [Modularity: neither can change or ship alone.],
  [Screen code queries the database "just this once".], [Layering: validation and permission rules are skipped (an architecture sinkhole).],
  [A second module starts writing another module's table.], [Data ownership: one writer per piece of data is gone.],
  [p95 response time creeps up 50 ms each release.], [Performance: no single change looks guilty.],
  table.cell(rowspan: 3)[*Vitality*], [The business adds a new region, channel or customer type.], [The drivers the style was chosen for.],
  [Load is 10× what the style was sized for, or the team grew from 4 to 30.], [Assumptions behind "a monolith is enough".],
  [A mandated platform or a key product reaches end of life.], [The technology landscape criterion.],
)

#lecture("L2 anti-patterns")[
  Decay has a name from L2: the *architecture sinkhole*, where a deliberate layered design is hollowed out by "temporary" bypasses. Was there ever a design? Yes, then it eroded → sinkhole. Never → *accidental architecture*. One class doing every job → *God Object*.
]

#key[
  *Checking once, at launch, is useless against decay.* Decay needs checks that re-run on every change (fitness functions, next section). Vitality needs people: a periodic review of whether the drivers still hold.
]

#selftest[
  #q[Distinguish architecture vitality from structural decay.][Vitality asks whether the chosen architecture is still viable given business and technology change over years. Decay is the gradual erosion of characteristics by everyday code and design changes.]
  #q[A code scan finds 30 places where controllers call repositories directly, all added as "temporary" fixes. Name the anti-pattern and the eroded characteristic.][Architecture sinkhole (a deliberate layered design eroded); layering, so business validation and permission checks are skipped and schema changes ripple into the UI.]
]

= Fitness functions

#key[
  A *fitness function* is an objective, often automated, pass/fail test that measures whether the system still meets an *architecture characteristic* as it evolves. Unit tests guard what the system *does*; fitness functions guard the *qualities* it was designed to have.
]

#flow([Pick a characteristic], [Set a measurable threshold], [Automate the check], [Fail loudly (red build or alert)], color: c-arc)

A fitness function is *L6's measurable requirement, automated*. It is also the *Compliance* line of an ADR, proven on every change. Anchor each threshold in *one agreed place*, so every person and every tool works from the same number.

#remember[
  *Every fitness function has four parts:* *what is measured* (exactly what is counted or timed) · *where it runs* (CI build, pre-release load test, production monitor, scheduled report) · *the pass/fail threshold* (with units and conditions) · *automated or manual* (automated for most; a manual review is allowed but weaker).
]

=== Worked examples: a grocery delivery platform

Modules: Catalogue, Cart & Ordering, Slots (delivery time windows), Payment, Dispatch. Events include `ORDER_PLACED`, `PAYMENT_CAPTURED`, `SLOT_HELD`.

#{
  set text(size: 8.8pt)
  table(
    columns: (auto, auto, 1fr, auto, auto),
    table.header[\#][Kind · -ility][What is measured (all automated)][Where it runs][Pass/fail],
    [1], [Structural · modularity], [Dependency cycles between modules, from an import scan.], [CI build], [Zero cycles],
    [2], [Structural · layering], [Presentation classes that import persistence (repository) code.], [CI build], [Zero violations],
    [3], [Structural · data ownership], [Modules other than Ordering that write the orders table.], [CI build], [Zero foreign writers],
    [4], [Operational · performance], [Checkout response time at 800 simulated concurrent shoppers.], [Pre-release load test], [p95 < 1.5 s],
    [5], [Operational · availability], [Share of successful order requests over a rolling 30 days.], [Production monitor], [≥ 99.9 %],
    [6], [Operational · responsiveness], [Time from `ORDER_PLACED` published to the order showing in the picker's read model.], [Production monitor], [p99 < 5 s],
    [7], [Data integrity], [Delivery slots holding more orders than their capacity.], [Nightly report], [Zero],
    [8], [Data integrity], [`PAYMENT_CAPTURED` events with no matching order, or orders paid twice.], [Nightly reconciliation], [Zero],
    [9], [Security · audit], [Refunds over \$100 without an approver recorded in the audit log.], [Nightly report], [Zero],
  )
}

Notice the spread. *Structural* checks (1--3) run in CI and can block a merge before decay ships. *Operational* checks (4--6) need realistic load, so they run in a load test or in production. *Data-integrity* checks (7--9) test a *business rule*, not code: a scheduled report that must find zero bad records is a valid fitness function.

#compare(
  [Fitness function: the checkout should be fast and reliable.],
  [Checkout p95 < 1.5 s at 800 concurrent shoppers, measured by an automated load test in the release pipeline; the release is blocked if it fails.],
)

#trap[
  *A fitness function that cannot fail is not one.* "Code is reviewed for quality" has no threshold. "The system uses a cache" names a tactic, not a measure. If you cannot say what number turns the build red, rewrite it. On the exam, write all four parts in one line, then link it to a decision ("this keeps ADR-001's consistency promise true").
]

#selftest[
  #q[Define a fitness function and say how it differs from a unit test.][An objective, often automated, pass/fail test that an architecture characteristic still holds as the system evolves. A unit test checks behaviour (what the system does); a fitness function checks a quality (how well, how structured).]
  #q[Write a structural fitness function that enforces "one writer per piece of data" for a clinic's appointments table.][Measure: code paths outside the Scheduling component that insert or update the appointments table (static scan). Where: CI build. Threshold: zero. Automated: yes; the build fails on any violation.]
  #q[Write an operational fitness function for a ferry booking site whose seat map must stay usable when summer sailings open.][Measure: seat-map load time under simulated opening-day traffic (e.g. 20× normal). Where: pre-release load test. Threshold: p95 < 2 s. Automated: yes.]
  #q[Give one data-integrity fitness function for a pet daycare and say where it runs.][E.g. count nights where a kennel has more than one dog booked; nightly scheduled report; threshold zero; automated.]
]

= Validation beyond tests

Fitness functions are the engine, but validation combines automated and human checks, and it is never purely technical. Automated checks catch the *measurable*; reviews and stakeholders catch the *rest*. Give every ADR a *revisit trigger* ("revisit if order volume triples") so the human checks have a clear signal.

#table(
  columns: (auto, 1fr, 1.3fr),
  table.header[Check][What it is][What it catches (grocery example)],
  [*Automated checks*], [Fitness functions, CI gates, static analysis. The tireless first line.], [Checkout p95 rose from 1.2 s to 1.6 s after a new promotion query: the build fails.],
  [*Code and design reviews*], [Human judgement on what tools cannot measure: clarity, intent, fit to the domain.], [A new "Customer" class merges delivery addresses with marketing preferences. No test fails, but a reviewer spots two bounded contexts in one model.],
  [*ADR consequences*], [If you cannot justify a standard's consequences, it is probably not a good standard.], [A proposed standard says "all modules call Payment synchronously". Its cost (checkout fails whenever Payment is slow) cannot be justified, so it is rejected.],
  [*Stakeholder trade-offs*], [Does the architecture still support the mission? A conversation, not a metric.], [The business now wants same-hour delivery; the slot model was built for two-hour windows. A vitality question raised in a meeting, not by a build.],
)

#selftest[
  #q[Name the four parts of validation in L8.][Automated checks (fitness functions, gates, static analysis), code and design reviews, ADR consequences, stakeholder trade-offs.]
  #q[Give an example of a problem a design review catches that no fitness function would.][E.g. two different meanings of a term merged into one model (a hidden bounded-context clash), unclear names or responsibilities, a design that does not fit the domain.]
  #q[How can an ADR's Consequences section act as a validation check?][If the negative consequences of a standard cannot be justified against the drivers, the standard itself is probably wrong and should be revisited.]
]

= Deliberate hybrids and the mixology matrix

No real system is one pure style. A *hybrid* combines styles on purpose, using each where its strengths fit. Hybrids happen for three reasons:

- *Different parts have different needs.* Checkout must be fast and never lose an order; a monthly report crunches large volumes.
- *Systems grow and outlive their first design.*
- *Old and new must run side by side during a migration* (the Strangler, §9).

#compare(
  wrong-label: "✗ Accidental hybrid",
  right-label: "✓ Deliberate hybrid",
  ["We ended up with three databases, a queue nobody monitors and a cron job. No one knows why."],
  [Booking publishes `APPOINTMENT_BOOKED`; Reminders consumes it, so a slow SMS provider never blocks a booking. Cost: a reminder can arrive up to a minute late. Recorded in ADR-002.],
)

=== The matrix

Rows are a *base* architecture; columns are a pattern you *fold in*. Read a cell as "how well do these combine, and how?"

#{
  set text(size: 8.8pt)
  table(
    columns: (auto, 1fr, 1fr, 1fr, 1fr),
    table.header[Base ↓ · Add →][\+ MVC][\+ Layered][\+ Event-driven][\+ Microservices],
    [*Monolith*], [*Very common:* the one app's UI is organized as MVC], [*By definition:* logical layers in one process], [*Possible:* the monolith publishes events so new parts can react], [*N/A:* you strangle, not combine],
    [*Client-server*], [*The standard:* an MVC client talking to an API], [*Very common:* API, business, persistence on the server], [*Good:* async work plus push to the client], [*Modern:* services behind a gateway],
    [*Microservices*], [*Inside a service:* a frontend service or micro-frontends], [*Inside a service:* each service has its own layers], [*Very common:* the cloud-native pairing], [_Is the base_],
    [*Event-driven*], [*Can be:* inside a complex consumer], [*Can be:* listen, process, persist inside a consumer], [_Is the base_], [*Very common:* events are *how* they talk, services are *what* they do],
  )
}

#remember[
  *The diagonal is your base; everything off it is a deliberate mix.* "N/A" means *replace, not combine*: going from a monolith to microservices is the Strangler journey, not a hybrid. And always say *which part* the added pattern applies to.
]

=== Worked example: a clinic booking monolith

A walk-in clinic runs a layered monolith. When a patient books, the booking code calls the SMS provider *synchronously* to send a confirmation. When the provider is slow, booking requests hang and the front desk queue grows.

#grid(
  columns: (1fr, 1fr),
  column-gutter: 12pt,
  [
    #text(font: sans, size: 8pt, weight: "bold", fill: c-trap)[BEFORE: the booking waits for SMS]
    #msgflow(("Patient app", "Booking", "SMS provider"), (
      ("Patient app", "Booking", "BookAppointment", "sync"),
      ("Booking", "SMS provider", "SendText", "sync"),
      ("SMS provider", "Booking", "ok (4 s later)", "reply"),
      ("Booking", "Patient app", "booked", "reply"),
    ), gap: 2.3, scale: 0.85, legend: false)
  ],
  [
    #text(font: sans, size: 8pt, weight: "bold", fill: c-tip)[AFTER: event-driven for reminders only]
    #msgflow(("Patient app", "Booking", "Reminders"), (
      ("Patient app", "Booking", "BookAppointment", "sync"),
      ("Booking", "Patient app", "booked", "reply"),
      ("Booking", "Reminders", "APPOINTMENT_BOOKED", "async"),
      ("Reminders", "Reminders", "SendText", "sync"),
    ), gap: 2.3, scale: 0.85, legend: false)
  ],
)

#model[
  *Base:* keep the layered monolith. *Fold in:* event-driven, only for notifications (the Monolith × Event-driven "possible" cell). Booking publishes `APPOINTMENT_BOOKED` and returns; a Reminders consumer sends the text. *Accept:* a late confirmation now and then, plus a broker to run. *Buy:* booking no longer depends on the SMS provider. *Fitness functions:* booking p95 < 800 ms with the provider stubbed to time out (load test); reminder lag p95 < 60 s (production monitor).
]

=== The benefit and the bill

#block(breakable: false, tradeoff(
  [Bottleneck reduction (producers decoupled from consumers) · back-pressure (queues absorb spikes) · scale the parts that need it · a responsive UI while work happens async.],
  [More complexity to design and debug · harder testing (async flows, eventual consistency) · operational overhead (more parts to deploy and monitor) · less control over the end-to-end flow.],
))

Only adopt the complexity where the benefit is real. *Evolving is choosing and validating again, on a smaller scope*: pick a pattern for one part, then let the fitness functions confirm nothing else broke.

#selftest[
  #q[Give the three reasons real systems become hybrids.][Different parts have different needs; systems grow and outlive their first design; old and new must coexist during a migration (Strangler).]
  #q[What does "N/A" mean in the Monolith × Microservices cell?][You do not combine them; you replace the monolith piece by piece with services (the Strangler migration).]
  #q[A gym app's layered monolith slows down every evening when a heavy attendance report runs. Using the matrix, what would you fold in, where, and at what cost?][Keep the layered monolith. Fold in event-driven for the reporting part: check-ins publish `MEMBER_CHECKED_IN`, and a reporting consumer builds its own read model, so the report no longer queries the live tables. Cost: reports lag slightly behind (eventual consistency) and a broker must be operated.]
]

= Event-driven as glue

From L4 and L7 you know events decouple components: the publisher states a past fact and moves on, and any number of subscribers react. That is exactly why event-driven is layered onto almost every base style as the *glue*.

#table(
  columns: (auto, 1fr),
  table.header[Pairing][How the glue works],
  [*+ Microservices*], [Services talk through events for the loosest coupling; the cloud-native default. Events are *how*, services are *what*.],
  [*+ Layered / microkernel / pipeline*], [Event mechanisms bolt onto a structured base to add responsiveness and decoupling (for example, a slow side job moved to a consumer).],
  [*+ Legacy monolith*], [The monolith publishes events so new systems can react: modernize without rewriting.],
)

=== Worked example: a library monolith that learns to publish

The library's old circulation monolith is too risky to rewrite. It is changed in one small way: after each loan transaction commits, it publishes an event. Two new components subscribe; neither required a change to the monolith beyond publishing.

#busflow((
  ("Circulation", "COPY_BORROWED", ("Analytics",)),
  ("Circulation", "COPY_RETURNED", ("Holds Notifier", "Analytics")),
  ("Holds Notifier", "PATRON_NOTIFIED", ()),
))

Adding Analytics later changes nothing upstream: *adding a subscriber does not change the publisher*. Each consumer owns its own read model and scales on its own.

#key[
  *Why it works as glue:* async messaging removes bottlenecks, applies back-pressure when requests pile up, and lets parts scale independently. Any base style can borrow those benefits. (Lab 3's services on a message queue were exactly this: an event-driven hybrid over independent components.)
]

#trap[
  *Glue is not a substitute for an answer you need now.* If the user must know immediately whether a kennel or a bike is free, that check is a synchronous call inside the owner's consistency boundary. Use events for things that may happen *after* the fact (notify, report, update a read model), and give each event-driven path a lag fitness function plus idempotent consumers, since queues redeliver.
]

#selftest[
  #q[Why is event-driven called the "universal glue"?][Because events decouple producers from consumers, so they can be added to almost any base style (microservices, layered, legacy monolith) to gain responsiveness, back-pressure and independent scaling.]
  #q[A monolith publishes `COPY_RETURNED`. A new Recommendations service wants it. What must change in the monolith?][Nothing: a new subscriber registers on the bus; the publisher is unchanged.]
  #q[Name one thing that should stay synchronous even in an event-driven hybrid, and why.][A check whose answer the user needs before continuing, such as "is this slot still free?"; it must be answered by the data owner inside its consistency boundary, not eventually.]
]

= Evolving: the Strangler

You rarely get to replace a working legacy system all at once. The *Strangler* pattern (named after the strangler fig, which grows around a host tree until it replaces it) replaces it *piece by piece*.

#flow([1 · Put a router in front of the legacy system], [2 · Pick one slice], [3 · Build it as a new component with its own data], [4 · Re-point that route], [5 · Repeat], [6 · Retire the empty legacy system], color: c-arc)

=== Worked example: the library, slice one

The library's monolith handles loans, holds and fines. Fines change most often (new fee rules every year) and touch little else, so they go first. A router (or API gateway) sits in front. Requests for fines now go to the new Fines service; everything else still reaches the monolith. Fines learns what it needs from the events the monolith already publishes.

#align(center, components(
  (
    ("Router", "routing rules only", 0, 0, true),
    ("Legacy monolith", "loans, holds (fines retired)", 5, 1.25, true),
    ("Fines service", "fines, payments of fines", 5, -1.25, true),
  ),
  (
    ("Router", "Legacy monolith", "loans, holds", "sync"),
    ("Router", "Fines service", "fines", "sync"),
    ("Legacy monolith", "Fines service", "COPY_RETURNED (late)", "async"),
  ),
  w: 3.1,
))

In steps: (1) the router goes in, every route still points at the monolith, nothing visible changes; (2--3) the Fines service is built, owning the fines data and computing fees from `COPY_RETURNED`; (4) the fines route is re-pointed, and for a while a temporary fitness function compares old and new totals (nightly report, zero mismatched balances); (5) Holds, then Loans follow; (6) when no route points at the monolith, it is switched off.

#block(breakable: false, tradeoff(
  left-label: "Strangler buys",
  right-label: "Strangler costs",
  [Low risk: each step is small and can be rolled back by re-pointing one route. Value ships early. The old system keeps working throughout.],
  [A long period running two systems; a router to operate; data must be split and kept in step (events) during coexistence; discipline to actually finish.],
))

#trap[
  Two classic failures. *The new service writes the legacy tables* (shared database), so the boundary never really exists and both systems must change together. *The migration stalls* halfway, leaving a permanent accidental hybrid: give the plan a retirement step and track it.
]

#selftest[
  #q[List the Strangler steps in order.][Put a router in front of the legacy system; pick one slice; build it as a new component with its own data; re-point that route; repeat for each slice; retire the legacy system when nothing routes to it.]
  #q[How do you choose which slice to strangle first?][Pick one with high change pressure (or pain) and few dependencies on the rest, so moving it delivers value and stays low risk.]
  #q[Why is "Monolith + Microservices" marked N/A in the matrix while the Strangler still has both running?][The matrix marks it N/A because you do not combine them permanently; coexistence during a Strangler is a temporary state on the way to replacing the monolith.]
]

= Layered and MVC placement

Most components you design still have a layered inside, and anything with a UI uses MVC. Project Part 2 asked you to map your design this way, and Q2/Q3 can ask where a responsibility *lives*.

=== Two cuts of the same code

*Layered* cuts by altitude: Presentation → Business → Persistence → Database. Layers are *closed*: each calls only the layer directly below. *MVC* cuts the user interaction into three roles. They answer different questions, so you need both:

- Layer = *where* does it belong? (which direction code may depend: only downward)
- MVC role = *what* does it do in the interaction? (View shows, Controller routes, Model holds data and rules)

#align(center, block(width: 85%, {
  set text(font: sans, size: 8.5pt)
  let lay(body) = block(width: 100%, height: 100%, fill: wada-drab.lighten(70%), stroke: 0.8pt + c-drab-ink, radius: 3pt, inset: 6pt, align(horizon, body))
  let role(body, col) = block(width: 100%, height: 100%, fill: col.lighten(80%), stroke: 0.8pt + col, radius: 3pt, inset: 6pt, align(horizon, body))
  grid(
    columns: (1.1fr, 1fr, 1fr),
    rows: (34pt, 34pt, 34pt, 26pt),
    gutter: 5pt,
    lay[*Presentation*: interact with the user], role([*View*: output, renders, "dumb"], c-turq-deep), role([*Controller*: input, thin, calls one Model method], c-turq-deep),
    lay[*Business*: rules, application state], grid.cell(colspan: 2, rowspan: 2, role([*Model* (a role, not one class): its rules half lives in Business, its data half (repositories) in Persistence. Swap the database and only the Persistence half changes.], c-sienna-ink)),
    lay[*Persistence*: the only code that touches the DB],
    lay[*Database*], grid.cell(colspan: 2, align(horizon, text(fill: c-muted)[never called by the View or the Controller directly])),
  )
}))

#key[
  *MVC is a presentation-layer pattern, not a system architecture.* It sits *inside* the layers (containment, not substitution) and can live inside a monolith, a client, or one microservice. View and Controller are the contents of Presentation; the Model's code lives in Business and Persistence.
]

=== Where does it live? A pet daycare

#{
  set text(size: 9.2pt)
  table(
    columns: (1.4fr, 1fr, 1.6fr),
    table.header[Responsibility][Layer · role][Why],
    [Show "pick a date" when the date field is empty], [Presentation · View], [Pure user feedback; no rule involved.],
    [Reject a stay if the dog's vaccination has expired], [Business · Model], [The authoritative rule. A client-side check is a nice extra, but the client can be bypassed.],
    [Is a kennel free on those nights?], [Persistence (asked by Business)], [The data is the source of truth; Business asks, Persistence queries, Business decides.],
    [Apply the second-dog discount], [Business · Model], [A pricing rule; changes for business reasons, not UI reasons.],
    [Send a confirmation text], [Business, via an adapter], [Business decides a text is owed and what it says; the provider call goes out through an adapter, like the database.],
  )
}

=== The fat-controller trap

#trap[
  *The fat controller.* The Controller is the easiest place to "just add" logic, so rules, pricing and SQL creep into it. Then the mobile app and the web app each have a controller with a *different copy* of the rule, nothing can be tested without HTTP, and screen-to-database calls hollow out the layers (a sinkhole). In MVC terms: the Controller is supposed to be *thin* and the View *dumb*; everything of substance belongs in the Model.
]

#grid(
  columns: (1fr, 1fr),
  column-gutter: 10pt,
  ```txt
  # FAT controller: every layer in one
  on_book(dog, nights):
    if dog.vaccine_expired(): error()
    price = nights * 45
    if owner.dogs > 1: price *= 0.9
    db.run("INSERT INTO stays ...")
    sms.send(owner.phone, "Booked")
    show(confirm_page)
  ```,
  ```txt
  # THIN controller: route, delegate
  on_book(dog, nights):
    r = stay_service.book(dog, nights)
    if r.ok: show(confirm_view, r)
    else:    show(form_view, r.reason)
  # rules, price, notify: stay_service (Business)
  # save: stay_repository (Persistence)
  ```,
)

A fitness function keeps it fixed: "*no class in the controllers package imports a repository or database client*; CI build; zero violations." That is the layering rule from §5 turned into a gate.

=== Trace one request: booking a stay

#{
  set text(size: 9pt)
  table(
    columns: (auto, auto, 1fr, 1fr),
    table.header[\#][Layer · role][Action or decision][Data / failure response],
    [1], [Presentation · View], [Owner fills the form and taps Book.], [Empty date → inline "pick a date", no request sent.],
    [2], [Presentation · Controller], [Reads dog ID and nights; calls `stay_service.book()`.], [Malformed input → form view with message.],
    [3], [Business · Model], [Checks the vaccination rule.], [Expired → "vaccination needed", nothing saved.],
    [4], [Persistence · Model], [Business asks the repository for a free kennel.], [Reads kennel calendar.],
    [5], [Business · Model], [Decides: kennel free? Apply discount, compute price.], [None free → "full on those nights, try other dates".],
    [6], [Persistence · Model], [Saves the stay and holds the kennel in one transaction.], [Writes stay + kennel hold (one consistency boundary).],
    [7], [Business · Model], [Publishes `STAY_BOOKED` for the text reminder.], [Notifier slow → booking still succeeds; text sent later.],
    [8], [Presentation · View], [Controller picks the confirmation view; View renders it.], [Shows price and dates.],
  )
}

#tip[
  In a microservices answer, say it in one line: "the frontend uses MVC; each service is layered inside; services talk through events." That is three cells of the mixology matrix at once, and it shows you know MVC rides *inside* a style.
]

#selftest[
  #q[Where do the View, Controller and Model live in a layered app?][View and Controller in Presentation. The Model is a role split across Business (rules and state) and Persistence (data access).]
  #q[Why does it matter that the Model spans two layers?][Rules and storage change for different reasons; the split lets you swap the database by changing only the Persistence half, with no business rule touched.]
  #q[Describe the fat-controller trap and one consequence.][Business rules, pricing or database calls placed in the Controller. Consequences: rules duplicated across clients, untestable without HTTP, Presentation reaching the database (a sinkhole).]
  #q[Where does "reject a gym class booking if the member's account is frozen" belong, and why not the View?][Business (Model): it is an authoritative rule. A View check can be bypassed, so at most it duplicates the rule for quick feedback.]
]

#summary[
  #table(
    columns: (auto, 1fr),
    table.header[Concept][Remember],
    [No best style], [Only the *least-worst trade-offs* for the ranked characteristics. Name what you buy *and* what you pay. Monolithic = simplicity and consistency now; distributed = scale and flexibility later.],
    [Decision criteria], [Domain, characteristics, data, business drivers, team skills, technology landscape, org strategy, trade-offs, trends, feedback and iteration. Top characteristic → style → cost → ADR.],
    [Four questions], [Top three · which conflict (the central trade-off) · which part differs · how you will know in a year (fitness function).],
    [Bounded context], [Same word, different meaning (Book = title / copy / purchase) = two models = two candidate components. A consistency boundary. One shared model → Big Ball of Mud.],
    [Vitality vs decay], [Vitality: is the old choice still viable? Decay: everyday changes erode -ilities. Validate continuously.],
    [Fitness function], [Objective, often automated pass/fail test of a characteristic. *Measure · where it runs · threshold · automated.* Structural (CI: no cycles, layering, one writer), operational (load test / production: p95, availability, lag), data integrity (nightly report: zero bad records).],
    [Beyond tests], [Automated checks + design reviews + ADR consequences + stakeholder trade-offs. Give ADRs revisit triggers.],
    [Hybrids], [Different needs, growth, migration. Deliberate = reason + named part + cost + ADR. Matrix: diagonal = base, off-diagonal = mix, N/A = replace (Strangler).],
    [Event-driven glue], [Async removes bottlenecks, adds back-pressure, independent scale. Bill: eventual consistency, harder testing, ops. Keep "need it now" checks synchronous.],
    [Strangler], [Router in front → one slice → new component with own data → re-point → repeat → retire. Don't share legacy tables; finish the job.],
    [Layered + MVC], [Closed layers, depend downward. View + Controller in Presentation; Model = Business + Persistence. MVC is a presentation pattern. Thin controller, dumb view.],
  )
]
