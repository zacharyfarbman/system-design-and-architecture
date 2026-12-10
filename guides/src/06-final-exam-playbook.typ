#import "template.typ": *
#import "diagrams.typ": *

// ---------------------------------------------------------------------
// Local helpers for this guide only
// ---------------------------------------------------------------------
// a blank to fill in on a template line
#let b(w) = box(width: w, height: 0.8em, stroke: (bottom: 0.5pt + c-muted.lighten(25%)))
// an answer-template box, the shape the exam paper gives you
#let tpl(title, hits: none, body) = block(
  width: 100%,
  breakable: false,
  stroke: 0.8pt + c-exam.lighten(55%),
  radius: 4pt,
  inset: (x: 10pt, y: 8pt),
  fill: white,
)[
  #set par(justify: false, leading: 0.7em)
  #set text(size: 9.3pt)
  #text(font: sans, weight: "bold", size: 8.5pt, fill: c-exam, tracking: 0.4pt, upper(title))
  #v(-3pt)
  #body
  #if hits != none {
    v(-2pt)
    text(size: 8.3pt, fill: c-turq-deep)[*Marks for:* #hits]
  }
]
// why the strong answer scores
#let scores(body) = block(width: 100%, above: 6pt, below: 12pt, inset: (x: 9pt, y: 6pt), fill: wada-turquoise.lighten(78%), radius: 3pt)[
  #set text(size: 9.3pt)
  #text(font: sans, weight: "bold", size: 8pt, fill: c-turq-deep)[WHY THE STRONG ANSWER SCORES] \
  #body
]
#let part(n, marks, body) = block(above: 13pt, below: 6pt, breakable: false)[
  #text(font: sans, weight: "bold", size: 10pt, fill: c-exam)[(#n)] #h(3pt) #body #h(1fr) #text(font: sans, size: 8pt, fill: c-muted)[#marks]
]
#let box-check = text(font: sans, fill: c-mem)[☐]

#show: guide.with(
  title: "Final Exam Playbook",
  subtitle: "The format, the five why moves, answer templates, two fully worked cases and the traps that cost marks",
  accent: c-exam,
  exam: "FINAL · DEC 11",
  intro: callout("What the final asks for", c-key)[
    *Three questions, each with an answer template.* Q1 is an event-driven / microservices case "that kind of looks like" Labs 3 and 4: you get the diagrams and answer questions about them. Q2 and Q3 are project-style: "here's the situation, tell me the possible responsibilities, how you componentized it, and *why*." The professor was blunt about where the marks are: not "I put this in the component", but *why* you put it there. This guide gives you a sentence for every why, a template for every likely box, and two cases worked end to end.
  ],
)

#set text(size: 9.8pt)
#set par(leading: 0.6em, spacing: 0.85em)
#show table: set text(size: 9pt)

= The exam format

#table(
  columns: (auto, 1fr, 1fr),
  table.header[][Question 1][Questions 2 and 3],
  [*The prompt*], [A case like the event-driven and microservices labs, *with diagrams*: bus subscriptions, message flows, maybe a lifecycle.], [A new situation in the style of Project Parts 1 and 2: stakeholder needs, constraints, a little context.],
  [*What you do*], [Read the diagrams: who publishes, who subscribes, which arrows wait, what breaks on failure, what changes when a feature is added.], [Name the responsibilities, group them into components with the data each owns, and justify every grouping.],
  [*Main sources*], [L4, L7, Lab 3, Lab 4 (and Lab 2 for retries and timeouts)], [L6, L7, L8, Lab 5, Project Parts 1–2],
  [*Where the marks are*], [Naming the exact event or arrow, its consequence, and the fix], [The *why*: data, change, lifecycle, characteristic, cost],
)

*The answer format is a template, not an essay.* Each part tells you what to write: "a couple of sentences here, a couple of sentences here." You don't need long paragraphs; you need *short, labelled sentences* that each carry a reason. This is L1's two laws turned into marks: *everything is a trade-off* (so name the cost) and *why is more important than how* (so give the because). A good box has three things:

#flow([*Claim*: what you chose], [*Because*: one or two of the five moves], [*Cost*: what the choice costs you], color: c-exam)

#tip[
  - Read all three questions first. Q1 usually needs the least writing; bank it, then spend your time on the why boxes in Q2 and Q3.
  - *Use the template's labels* ("Component: … Owns: … Why: … Cost: …") and *the case's nouns* ("playroom", not "resource"). A marker ticking boxes finds your points faster.
  - "A couple of sentences" means two or three. A fourth rarely adds marks; a missing *because* always loses them.
]

#selftest[
  #q[What is Q1 about, what are Q2 and Q3 about, and where do the marks sit in Q2 and Q3?][Q1: an event-driven / microservices case with diagrams, like Labs 3–4. Q2–3: a project-style situation: name responsibilities, componentize, justify. The marks sit in the why, not the list.]
  #q[State the two laws of software architecture from L1 and link each to the exam.][Everything is a trade-off (name the cost); why matters more than how (the marks are in the justification).]
]

= The five why moves

Every "why did you group it this way?" box is answered with the same five moves. Two or three per decision is a strong answer. *Always end with Cost.*

#table(
  columns: (auto, 1fr, 1fr),
  table.header[Move][One-line test (ask it of the case)][Sentence stem for your answer],
  [*Data*], [Does exactly *one* component write this? If two would, the boundary is wrong.], [_"It is the only component that writes …"_],
  [*Change*], [Would a change to this rule force a change to that one? Different change drivers (a regulator, pricing, operations) point to separate components.], [_"It changes when … changes, at a different rate from …"_],
  [*Lifecycle*], [Do they move the *same* thing through its states, or must two writes succeed or fail *together*? Then one consistency boundary.], [_"… and … must succeed or fail together, so …"_],
  [*Characteristic*], [Is there a measurable need (load, uptime, latency, audit) on *one part*? That part may need its own boundary or deployable.], [_"… peaks at …, so it scales / fails on its own."_],
  [*Cost*], [What do you now pay: a hop, eventual consistency, one more contract, more to run? If you can't name it, you haven't found it.], [_"The trade-off is …, acceptable because …"_],
)

=== The moves on one decision

#case("Gym class booking: should the waitlist be its own component?")[
  A gym sells spots in fitness classes (20 spots each). When a class is full, members join a waitlist. When someone cancels, the first person on the waitlist gets the spot automatically.
]

#compare[
  "The waitlist is a separate feature, so I made it a separate microservice. This makes the system more scalable and easier to maintain."
][
  *Keep it inside Class Booking.* (Data) Booking, cancellation and waitlist promotion all write the same thing: the spot count for a class. (Lifecycle) A cancellation and the promotion of the next member must succeed or fail together, or the class goes over 20 or a spot is lost. (Cost) Class Booking gets bigger, but splitting would need a distributed transaction for a single seat, which costs far more.
]

#scores[
  The weak answer names a feature, not a reason, and "scalable" names no part and no number. The strong answer uses three moves, each tied to a fact in the case (the shared spot count, the automatic promotion), and ends with a cost that is weighed, not just listed.
]

#remember[
  *Data · Change · Lifecycle · Characteristic · Cost.* Two or three per decision, each tied to a fact in the case, the last one always Cost. A characteristic counts only with *the part* and *the number*: "photos peak at 75 a minute at lunch, so Owner Updates scales on its own."
]

#selftest[
  #q[List the five why moves, each with its one-line test.][Data: one writer? Change: different change drivers? Lifecycle: shared states or one commit? Characteristic: a measurable need on one part? Cost: what it costs, and why that's acceptable.]
  #q[Rewrite this so it scores: "I put Payments in its own service for security."][E.g. "Payments is the only component that touches card data (Data), so the audited code stays small; its rules change with the payment provider, not booking policy (Change). Cost: one more call per booking, so it needs a timeout and a 'payment pending' state."]
]

= Two questions for every arrow

A Q1 diagram is a set of arrows. You don't need to memorize the diagram; you need to interrogate every arrow with the same questions. They give you nearly every Q1 answer.

#cards(
  ([1 · Does the sender need the answer now?], [*Yes* → a synchronous call (solid line). Justify the coupling: the sender waits, and fails if the receiver is down. *No* → an asynchronous event (dashed): publish the fact and move on.]),
  ([2 · Who owns the data?], [The arrow should point at the *owner* of what changes. Only the owner writes it; everyone else reads by event, by an API call, or from a read model. An arrow that writes into another component's data is a bug.]),
  ([3 · If it fails, what happens?], [The receiver is down, slow, or says no. Is there a timeout? Is the retry safe (idempotent)? Who hears the failure event, and what is undone (compensation)?]),
  color: c-exam, cols: 3,
)

Two follow-ups come straight out of L4. *Who decides what happens next?* If one component sends commands and waits for replies, that is orchestration (visible workflow, coupling to the coordinator); if each component reacts to events, that is choreography (loose, but the workflow is spread out and harder to trace). *Is it named right?* A past-tense fact (`COPY_RETURNED`) is an event: many may listen, and the sender doesn't care who. An imperative (`PlaceHold`) is a command: one receiver, and the sender expects it done.

=== Worked: a library holds flow

A patron asks to hold a book that is out on loan. Holds owns the hold queue, Catalog the list of copies, Loans who has each copy; Notify sends texts.

#align(center, msgflow(
  ("App", "Holds", "Catalog", "Loans", "Notify"),
  (
    ("App", "Holds", "PlaceHold", "sync"),
    ("Holds", "Catalog", "getCopies()", "sync"),
    ("Catalog", "Holds", "3 copies, 0 free", "reply"),
    ("Holds", "App", "queue position 4", "reply"),
    ("Loans", "Holds", "COPY_RETURNED", "async"),
    ("Holds", "Notify", "HOLD_READY", "async"),
  ),
  gap: 3.0, step: 0.6,
))

#table(
  columns: (auto, 1fr, 1fr, 1fr),
  table.header[Arrow][Answer now?][Who owns the data?][Verdict],
  [`PlaceHold`], [Yes: the patron wants a queue position on screen.], [Holds, the receiver.], [Sync, justified. Cost: Holds down = no holds.],
  [`getCopies()`], [Needs a count, but not *live* from Catalog.], [Catalog; Holds only reads.], [Couples every hold to Catalog's uptime. Option: a local read model fed by copy events (CQRS); cost: seconds stale.],
  [`COPY_RETURNED`], [No: Loans doesn't care who reacts.], [Loans owns the loan; Holds owns the queue.], [Async. Adding listeners never changes Loans.],
  [`HOLD_READY`], [No: a text can come a minute later.], [Holds; Notify owns its log.], [Async. Notify down = the event waits; nothing upstream fails.],
)

#trap[
  "Sync is bad, async is good" is not an answer. Async costs you eventual consistency, a harder trace, and failure handling you must design. The marks go to the student who says *why this arrow* needs (or doesn't need) the answer now, and what that costs.
]

#selftest[
  #q[State the two questions you ask of every arrow, plus the failure question.][Does the sender need the answer now? (sync / async) · Who owns the data? (only the owner writes) · If it fails, what happens? (timeout, safe retry, who hears it, what is compensated)]
  #q[An event on the bus is called `NOTIFY_OWNER`. What is wrong, and what should it be?][It is a command name (imperative) published as an event. Publish the fact, e.g. `INCIDENT_LOGGED`, and let Notify decide; or send a real command straight to Notify.]
]

= Answer templates

These are the boxes you are most likely to see. Learn the *shape*: each line is a sentence you can write in under a minute. The "Marks for" line is what a marker looks for.

=== Question 1 templates

#grid(
  columns: (1fr, 1fr),
  column-gutter: 8pt,
  row-gutter: 8pt,
  tpl("Read the flow", hits: [the events in order, who acts on each, and what the publisher does *not* know])[
    *Trigger:* #b(1fr) publishes #b(5em) \
    *Then:* #b(5em) hears it, does #b(1fr), publishes #b(5em) \
    *End state:* #b(1fr) \
    *Note:* the publisher doesn't know its subscribers.
  ],
  tpl("Find the bug", hits: [the exact subscription, the failure variant it breaks, a one-line fix, what stays the same])[
    #b(5em) subscribes to #b(5em) (the *request*), so it acts even when #b(1fr). \
    *Consequence:* #b(1fr) \
    *Fix:* subscribe to #b(5em) (the *success* fact). \
    *Unchanged:* the publishers.
  ],
  tpl("Sync or async?", hits: [the "answer now?" test applied to *this* arrow, and the coupling cost])[
    #b(5em) → #b(5em) is *sync* because the sender needs #b(1fr) now. \
    #b(5em) → #b(5em) is *async* because #b(1fr). \
    *Cost:* #b(1fr) (availability, waiting, or eventual consistency).
  ],
  tpl("Failure and compensation", hits: [the failure event, its subscribers, the undo in reverse order, and safe retries])[
    If #b(1fr) fails, #b(5em) publishes #b(5em). \
    #b(5em) undoes #b(1fr) (compensation). \
    *State:* #b(5em) moves to #b(5em). \
    *Retries* are safe because #b(1fr) (idempotency key).
  ],
)
#v(2pt)
#tpl("Add a consumer (a new feature)", hits: [the right event, "no publisher changes", and the difference between a reaction and a blocking step])[
  The new #b(6em) subscribes to #b(6em) because it is the fact that #b(1fr). #h(1em) No publisher changes; only the bus subscriptions do. \
  If the feature must *block* the flow (approve before the next step), it is a new step in the chain: #b(6em) must now wait for #b(1fr).
]

=== Questions 2 and 3 templates

#grid(
  columns: (1fr, 1fr),
  column-gutter: 8pt,
  row-gutter: 8pt,
  tpl("Responsibilities", hits: [business verbs, found with more than one lens, each traced to a need])[
    *Actor lens:* #b(1fr) \
    *Workflow lens:* #b(1fr) \
    *Event lens:* #b(1fr) \
    Name each one *verb + noun* ("Verify vaccinations"), never a technology ("VaccineAPI").
  ],
  tpl("Components and owned data", hits: [one writer per piece of data, business names, logical vs physical stated])[
    *Component:* #b(1fr) \
    *Responsibilities:* #b(1fr) \
    *Owns (only it writes):* #b(1fr) \
    *Boundary:* logical module / own deployable, because #b(1fr)
  ],
  tpl("Why this grouping", hits: [two or three of the five moves, tied to case facts, ending with the cost])[
    I grouped #b(4em) with #b(4em) because #b(1fr) (Data / Lifecycle). \
    I kept #b(4em) apart because #b(1fr) (Change / Characteristic). \
    *3-Question Test:* timing #b(1.5em) users #b(1.5em) drivers #b(1.5em) → #b(4em) \
    *Cost:* #b(1fr)
  ],
  tpl("Measurable requirement", hits: [metric + threshold + conditions, and no technology])[
    *Need:* "#b(1fr)" \
    *Requirement:* #b(5em) (metric) #b(4em) (threshold) when #b(1fr) (conditions) \
    *Characteristic:* #b(1fr) \
    *Tactic (not a requirement):* #b(1fr)
  ],
  tpl("Component contract", hits: [all six rows; every Write is fired by a transition; the consistency boundary stated])[
    *Reads:* #b(1fr) \ *Writes:* #b(1fr) \ *States:* #b(1fr) \ *Rules:* #b(1fr) \ *Failures:* #b(1fr) \ *Consistency boundary:* #b(1fr) must change together.
  ],
  tpl("ADR", hits: [a rejected option, a *negative* consequence, and a check that keeps the decision true])[
    *Title / Status:* #b(1fr) \ *Context:* #b(1fr) \ *Options:* (1) #b(4em) (2) #b(4em) (3) #b(4em) \ *Decision:* #b(1fr) \ *Consequences:* + #b(4em) − #b(1fr) \ *Compliance (fitness function):* #b(1fr)
  ],
)

#tip[
  The 3-Question Test (Lab 5) asks: different *timing*? different *users*? different *change drivers*? Two or more YES on one component is a SPLIT *signal*, not a verdict: a shared lifecycle or consistency group overrules it. Applied to two components that are already separate, a KEEP signal (one YES or fewer) means MERGE.
]

= Worked Q1: an event case

#case("Cityloop bike share: unlocking a bike")[
  A rider taps *Unlock* on a bike at a street dock. Four services share an event bus (FIFO, delivered to subscribers in the order listed).
  - *Rental* owns rides. It publishes `RIDE_REQUESTED` when the rider taps Unlock, and `RIDE_ENDED` when the bike is docked again.
  - *Payment* owns deposits. On `RIDE_REQUESTED` it puts a \$20 hold on the rider's card and publishes `DEPOSIT_HELD`, or `DEPOSIT_DECLINED` if the card fails.
  - *Dock* owns the locks. It releases the bike and publishes `BIKE_RELEASED`.
  - *Notify* texts the rider; *Analytics* counts rides.
]

The exam gives you diagrams like these: the bus as built, with the card approved and with the card declined.

#block(breakable: false, grid(
  columns: (1fr, 1fr),
  column-gutter: 6pt,
  align(center)[#text(font: sans, size: 8pt, weight: "bold", fill: c-muted)[CARD APPROVED] \ #busflow((
    ("Rental", "RIDE_REQUESTED", ("Payment", "Dock", "Analytics")),
    ("Payment", "DEPOSIT_HELD", ("Rental", "Notify")),
    ("Dock", "BIKE_RELEASED", ("Rental", "Notify", "Analytics")),
  ), scale: 0.82)],
  align(center)[#text(font: sans, size: 8pt, weight: "bold", fill: c-peach-ink)[CARD DECLINED] \ #busflow((
    ("Rental", "RIDE_REQUESTED", ("Payment", "Dock", "Analytics")),
    ("Payment", "DEPOSIT_DECLINED", ("Rental", "Notify"), "fail"),
    ("Dock", "BIKE_RELEASED", ("Rental", "Notify", "Analytics")),
  ), scale: 0.82)],
))

#part("a", "2 marks")[Read the flow: trace the approved unlock.]

#model[
  Rental publishes `RIDE_REQUESTED`; the bus delivers it to Payment, Dock and Analytics. Payment holds the deposit and publishes `DEPOSIT_HELD` (Rental and Notify hear it), and Dock releases the bike and publishes `BIKE_RELEASED`, which moves the ride to Active and triggers the rider's text. Rental never calls Payment or Dock: it learns the outcome only from events, so it doesn't know who its subscribers are.
]

#part("b", "3 marks")[Find the bug: what goes wrong when the card is declined, and how do you fix it?]

#compare[
  "The Dock service has a bug. It should check with Payment before it unlocks the bike, so Dock should call Payment first."
][
  Dock subscribes to `RIDE_REQUESTED`, the *request*, so it releases the bike before Payment has decided. When the card fails, Payment publishes `DEPOSIT_DECLINED`, but `BIKE_RELEASED` still follows: the rider leaves with no deposit. *Fix:* Dock subscribes to `DEPOSIT_HELD`, the *success* fact, instead of `RIDE_REQUESTED`. Rental and Payment don't change; only Dock's subscription does.
]

#scores[
  It names the exact subscription and *reads the failure diagram*: the bug is invisible on the happy path. It gives the consequence in business terms (a free ride), a one-line fix, and says what does *not* change. The weak answer adds a sync call, which couples Dock to Payment's uptime and misses that the bus already carries the answer. This is the Lab 3 pattern: subscribe to the success event, not the request.
]

#part("c", "3 marks")[Which arrows should be synchronous, and which asynchronous? Justify.]

Here is the corrected flow as a message-flow diagram (the bus is left out; each dashed arrow is an event delivered through it).

#align(center, msgflow(
  ("App", "Rental", "Payment", "Dock", "Notify"),
  (
    ("App", "Rental", "UnlockBike", "sync"),
    ("Rental", "App", "ride PENDING", "reply"),
    ("Rental", "Payment", "RIDE_REQUESTED", "async"),
    ("Payment", "Dock", "DEPOSIT_HELD", "async"),
    ("Payment", "Rental", "DEPOSIT_HELD", "async"),
    ("Dock", "Rental", "BIKE_RELEASED", "async"),
    ("Dock", "Notify", "BIKE_RELEASED", "async"),
  ),
  gap: 3.0, step: 0.6,
))

#compare[
  "All of them should be async, because async is faster and more scalable than sync, and microservices should be loosely coupled."
][
  Only `UnlockBike` (App → Rental) is *sync*: the rider is standing at the dock and needs an immediate "accepted, unlocking" answer, and Rental owns the ride, so it can answer alone. The hold and the release are *async*: Rental doesn't need their answers to reply. Making them sync would chain three services, and availability multiplies (0.999 × 0.999 × 0.999 ≈ 99.7%). *Cost:* the ride shows Pending for a few seconds (eventual consistency), so the app needs a status screen and a timeout.
]

#scores[
  It applies "does the sender need the answer now?" to *each* arrow and names who owns the answer. It quantifies the coupling cost of sync and names the cost of async (Pending, a timeout). "Faster and more scalable" is a slogan: async is often *slower* end to end.
]

#part("d", "3 marks")[The dock jams after the deposit is held. What happens, and what is compensated?]

#align(center, statemachine(
  (("Pending", 0, 0), ("Active", 3.6, 0), ("Ended", 7.2, 0), ("Cancelled", 0, -1.7)),
  (
    ("Pending", "Active", "BikeReleased", "ok"),
    ("Active", "Ended", "BikeDocked", "ok"),
    ("Pending", "Cancelled", "DepositDeclined | DockJammed | TimedOut", "fail"),
  ),
  initial: "Pending",
  final: ("Ended", "Cancelled"),
))

#model[
  Dock publishes `DOCK_JAMMED`. Payment subscribes and *releases the \$20 hold*: that is the compensating action, because there is no ACID transaction across Payment and Dock, so a saga undoes the completed step instead. Rental moves the ride Pending → Cancelled and Notify texts the rider to try the next bike. If Payment is *down*, `RIDE_REQUESTED` waits in the queue and the ride stays Pending; after 60 s Rental cancels it (`RIDE_CANCELLED`). Payment must handle that event idempotently: if it holds a deposit late for a cancelled ride, it releases it.
]

#part("e", "2 marks")[Add "Green Miles": riders earn 1 point per km ridden. What changes?]

#model[
  Green Miles subscribes to `RIDE_ENDED`, the fact that a ride actually finished (and carries its distance). Not `RIDE_REQUESTED`: that would credit declined and jammed rides, the same bug as part (b). No publisher changes: Rental already publishes `RIDE_ENDED`, so adding a subscriber is local. Contrast a fraud check that must approve the rider *before* the hold: that is a blocking step, so it changes the chain (Payment would then wait for `RIDER_CLEARED` instead of `RIDE_REQUESTED`).
]

#selftest[
  #q[In the Cityloop case, Analytics subscribes to `RIDE_REQUESTED`. Is that a bug?][Depends on the metric: right for *unlock attempts*; wrong for *rides taken* (use `BIKE_RELEASED` or `RIDE_ENDED`). Pick the event that is the fact you count.]
  #q[Why is the subscription bug invisible in the top (approved) diagram?][On the happy path the deposit is always held, so an early release looks the same. Only the failure variant exposes it.]
]

= Worked Q2/Q3: componentize and justify

#case("A pet daycare chain with six centres")[
  - *Owner:* "I book days for my dog on my phone, sometimes weeks ahead. If a day is full, put me on a waitlist and tell me when a spot opens."
  - *Centre manager:* "Each playroom has a legal cap: 12 large dogs or 20 small. We can never go over, not even by one."
  - *Front desk:* "At drop-off I need to know in seconds whether the dog's shots are current. Expired means no entry."
  - *Safety lead:* "Every bite or injury is logged, the owner hears about it within an hour, and the city inspector can ask for the record for two years."
  - *Finance:* "Owners buy 10-day packs or a monthly membership. A day comes off the pack when the dog goes home."
  - *Marketing:* "Staff post photos during the day. Around lunch about 1,500 go up in 20 minutes, and owners love them."
]

#part("a", "3 marks")[Identify the possible responsibilities.]

#model[
  *Actor lens:* Book a daycare day · Join a waitlist · Check a dog in and out · Log an incident · Post a photo update · Buy a pack or membership. \
  *Workflow lens* (book → drop off → stay → pick up → pay): Hold room capacity · Verify vaccinations · Redeem a pack day. \
  *Event lens:* `SPOT_OPENED` → Offer the spot to the next owner · `INCIDENT_LOGGED` → Notify the owner within an hour · Report occupancy (from booking and visit events). \
  The lenses agree on a "visit" (drop-off to pickup) separate from a "booking" (weeks ahead): that agreement is evidence for a boundary.
]

#part("b", "4 marks")[Show your components and the data each one owns.]

#align(center, components(
  (
    ("Reservations", "bookings, room counts, waitlist", 0, 0, false),
    ("Attendance", "visits (in, out, pickup)", 5.0, 0, false),
    ("Pet Health", "vaccine records", 10.0, 0, false),
    ("Occupancy", "read model only", 0, -2.2, false),
    ("Billing", "packs, memberships", 5.0, -2.2, true),
    ("Incidents", "incident reports", 10.0, -2.2, false),
    ("Owner Updates", "photos, messages", 10.0, -4.4, true),
  ),
  (
    ("Reservations", "Attendance", "DAY_BOOKED", "async"),
    ("Attendance", "Pet Health", "isCurrent()", "sync"),
    ("Reservations", "Occupancy", "DAY_BOOKED", "async"),
    ("Attendance", "Billing", "VISIT_ENDED", "async"),
    ("Incidents", "Owner Updates", "INCIDENT_LOGGED", "async"),
  ),
  w: 3.2, h: 1.1,
))
#align(center, text(size: 8pt, fill: c-muted)[Dashed = logical module in one "daycare core" deployable · solid = own deployable and database. Not drawn: `SPOT_OFFERED` from Reservations to Owner Updates.])

#compare[
  "Components: Frontend, Backend API, Database, Notification Service. Owners use the Owner Portal and staff use the Staff Portal."
][
  The seven components in the diagram, each named for a business capability (Reservations: book a day, hold capacity, run the waitlist; Attendance: check in and out; and so on), each with the data only it writes. Roles (owner, front desk, manager) are *authorization rules* inside components, not components.
]

#scores[
  The weak answer is a technical layering plus a split *by actor*, two traps from Project Part 1 feedback. It names no owned data, so no grouping can be justified. The strong answer gives every component a business name and one set of data, which is what makes part (c) possible.
]

#part("c", "6 marks")[Why did you group it this way? Justify at least two decisions.]

#compare[
  "I put booking, capacity and waitlist together because they are all about booking. Attendance is separate because microservices should be small. Billing is separate for security. This design is scalable and maintainable."
][
  *KEEP booking, capacity and waitlist in Reservations.* (Data) All three write the room count for a date. (Lifecycle) A booking may only become Confirmed if the count drops in the same transaction, and a cancellation must hand its spot to the next waitlisted dog atomically, or a room goes over its legal cap: one consistency group. \
  *SPLIT Attendance from Reservations.* The 3-Question Test gives three YES: different timing (weeks ahead vs at the door), different users (owners vs front desk), different change drivers (booking policy vs centre operations). A visit has its own lifecycle (CheckedIn → CheckedOut) and never commits with a booking, so nothing overrules the split. \
  *Cost:* Attendance learns about bookings by `DAY_BOOKED`, so a booking made seconds before drop-off may not show yet; the desk can look it up in Reservations as a fallback.
]

#scores[
  Each decision is labelled (KEEP / SPLIT), uses two or three moves tied to case facts (the legal cap, the door, the front desk), runs the 3-Question Test *and* checks the lifecycle override, and ends with a concrete cost and how it is handled. The weak answer says "about booking" (no move), "should be small" (a slogan), and "scalable" with no part or number.
]

Two more you could justify. *Incidents apart from Attendance:* (Change) its rules change with the city inspector and the insurer, not daily operations; (Data) reports are kept two years and no check-in code may edit them. *Owner Updates as its own deployable:* (Characteristic) 75 photos a minute at lunch must not slow check-in, so it scales and fails alone; cost: one more deployable, photos seconds late.

#part("d", "2 marks")[Write one measurable requirement.]

#model[
  *Need:* "the owner hears about it within an hour." *Requirement:* 99% of logged incidents produce an owner notification within 60 minutes of logging, measured monthly across all six centres. *Characteristic:* reliability of notification. *Tactic:* async `INCIDENT_LOGGED` with retries, and an alert on any incident still unnotified after 45 minutes. (Not "use a message queue": a technology is never a requirement.)
]

#part("e", "3 marks")[Give the contract for your most important component.]

#contract(
  name: "Reservations",
  reads: [Commands `BookDay`, `CancelBooking`, `AcceptSpot` from the app],
  writes: [`DAY_BOOKED`, `DAY_WAITLISTED`, `SPOT_OFFERED`, `BOOKING_CANCELLED`],
  states: [Requested → Confirmed or Waitlisted; Waitlisted → Offered → Confirmed; any → Cancelled],
  rules: [Never confirm above the room's cap for that dog size; waitlist is first come, first served; an offer expires after 2 hours],
  failures: [Room full → Waitlisted, not an error; offer not accepted in 2 h → offered to the next dog],
  boundary: [A booking's status and the room's count for that date change together, in one transaction],
)

#part("f", "3 marks")[Record one decision as an ADR.]

#adr(
  title: "ADR-03 Run Owner Updates as its own deployable",
  ctx: [About 1,500 photos are posted in 20 minutes around lunch, the same hour as many pickups. Check-in must stay fast (p95 under 2 s) during that burst.],
  options: [(1) A module inside the daycare core. (2) Its own deployable and photo storage, scaled out at lunch. (3) Email photos to owners, no in-app feed.],
  decision: [Option 2. Option 1 lets the photo burst slow check-in; option 3 loses the feature owners value most.],
  consequences: [Gains: scales and fails on its own; a photo outage never blocks a drop-off. Costs: one more deployable to run and monitor, a network hop, photos eventually consistent (seconds late), one more contract (`PHOTO_POSTED`).],
  compliance: [Fitness function in the pipeline: a load test posts 75 photos a minute while measuring check-in; the build fails if check-in p95 exceeds 2 s.],
)

#selftest[
  #q[Marketing wants grooming add-ons ("bath at 3 pm") booked with a daycare day. Own component or inside Reservations? Use the 3-Question Test and the lifecycle check.][Timing NO (booked together), users NO (owners), change drivers YES (groomers' schedule and prices) → KEEP signal. But grooming has its own capacity (groomer slots) and lifecycle and never commits with the room count, so a separate Grooming component hearing `DAY_BOOKED` is also defensible. Either earns marks if justified.]
]

= Traps that cost marks

#table(
  columns: (auto, 1fr, 1fr),
  table.header[Trap][Why it costs marks][Do this instead],
  [*Technical names*], ["Controller", "Gateway", "Console" say where code lives, not what the business does.], [Verb + noun: "Verify vaccinations".],
  [*Grouping by actor*], [An Owner and a Staff component both write bookings: two writers.], [Group by data and change; roles become permissions.],
  [*Slogan characteristics*], ["Scalable", "secure" with no part and no number.], [The part and the figure: "75 photos a minute".],
  [*Technology as a requirement*], ["Use Kafka" can't be tested and skips the reasoning.], [Metric + threshold + conditions.],
  [*Subscribing to the request*], [The service acts even when the step before it fails.], [Subscribe to the success fact.],
  [*Happy path only*], [Most Q1 bugs only show when something fails.], [Trace the failure variant every time.],
  [*Unjustified arrows*], [Sync couples uptime; async hides eventual consistency.], [Ask "answer now?" and name the cost.],
  [*Commands named as events*], [`PLACE_ORDER` on a bus reads as an order to one receiver.], [Past-tense facts: `ORDER_PLACED`.],
  [*ACID across services*], [Each service owns its database; there is no shared transaction.], [A saga, compensating in reverse order.],
  [*Retries without idempotency*], [A retried charge can charge twice.], [An idempotency key.],
  [*The test as a verdict*], [Splitting on 2+ YES when both share one lifecycle.], [Lifecycle and consistency overrule.],
  [*Too fine-grained*], [One component per table: every story crosses five services.], [One owner per story, short collaborator list.],
  [*ADR with no downside*], [Only upsides reads as a missed trade-off.], [A rejected option and a negative consequence.],
  [*Gateway as a suggestion*], [Direct calls skip auth and rate limits (the Lab 4 bypass).], [The gateway is the only way in.],
)

#selftest[
  #q[Spot the trap: "Requirement: the system must use a load balancer so check-in is fast."][Technology as a requirement. Rewrite: "p95 check-in under 2 s with 40 drop-offs per centre at 8 am"; a load balancer is only a tactic.]
  #q[Spot the trap: "Billing retries `ChargeMembership` three times if it times out."][No idempotency: a timeout doesn't mean the charge failed, so a retry can charge twice. Add a key (member + month) so repeats are ignored.]
]

= Also on the course

A small part of the final: know these well enough to use a term correctly in a why sentence.

=== L1–L3: the vocabulary

#table(
  columns: (auto, 1fr),
  table.header[Term][What it means, in one line],
  [*Architecture vs design*], [Architecture is structural, cross-cutting, hard to reverse ("no service reads another's database"); design is local and easy to change.],
  [*Cohesion · coupling*], [Cohesion: how much a module's parts belong together (want high). Coupling: how much modules depend on each other (want low).],
  [*Technical vs domain partitioning*], [Split by layer (UI, logic, data) or by business area (Booking, Billing). This course's components are domain partitions.],
  [*Monolith · Layered · MVC*], [Monolith: one deployable (Big Ball of Mud = no structure at all). Layered: closed layers; a *sinkhole* layer adds nothing. MVC organizes the UI and sits *inside* the layers.],
  [*The eight fallacies*], [The network is reliable, secure, homogeneous; latency and transport cost are zero; bandwidth is infinite; topology never changes; one administrator. All false.],
)

=== L9: the traffic layer

A request travels *DNS → load balancer → API gateway → service*. DNS finds the address (its *TTL* trades speed for agility: lower it before a migration, raise it after). The *load balancer* spreads traffic across *identical copies* of one service; the *gateway* routes to *different services* by URL and does auth, rate limiting and aggregation. Load balancer first, gateway second.

- *Vertical scaling* (a bigger box) is simple but has a ceiling and is still one point of failure. *Horizontal scaling* (more copies) survives a loss, if the rest can carry the load.
- *N-1:* the system still meets its target with any one server down. N-1 capacity = total − largest server. Headroom (capacity − target) is not the same as N-1.
- *Routing:* Round Robin for equal servers and equal requests; *weighted* Round Robin for servers of different sizes; *Least Connections* when request costs vary a lot. *Health checks* take dead servers out of rotation. *Sticky sessions* re-couple a user to one server; store session state in a shared cache instead.

#block(breakable: false)[#case("N-1 in one minute")[
  Target 6,000 requests per second. Fleet: one 4,000 + two 2,000 = 8,000 total. N-1 = 8,000 − 4,000 = *4,000*, below target: it fails, even with 2,000 of headroom. Four 2,000 servers also total 8,000, but N-1 = 8,000 − 2,000 = *6,000*: it passes. Smaller, equal servers lose less when one dies.
]]

=== L10: data physics

- *Cache-aside:* check the cache → hit: return it → miss: read the database, store the result in the cache, return it. Hit rate = hits ÷ requests.
- *LRU eviction:* when the cache is full, throw out the entry used least recently; reading an entry makes it recent again. *Locality:* repeats close together hit, repeats far apart miss.
- *Invalidation:* write-through (update cache and database together: always fresh, slower writes) or TTL (expire after a set time: fast, but stale for up to the TTL). Cache only what is safe to serve slightly old.
- *CAP:* when the network splits, choose per *operation*. *CP* refuses rather than risk a wrong answer (the last seat, a payment, a medical record). *AP* stays up and may serve stale data, healing later by eventual consistency (a like count, an unread badge).
- *Scale the database:* read replicas for read pressure (cost: replication lag), sharding for size (cost: cross-shard queries are hard).

#block(breakable: false)[#case("LRU in one minute")[
  A cache holds 2 entries. Requests: A, B, A, C, B. A miss, B miss, A *hit* (A is now most recent), C miss (evicts B, the least recently used), B miss (evicts A). One hit in five: a 20% hit rate. Reorder to A, A, B, B, C and you get two hits (40%): same cache, better locality.
]]

#summary[
  #set par(justify: false)
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 14pt,
    [
      *The exam* \
      #box-check Three questions, each with a template. Q1: event diagrams. Q2–3: responsibilities, components, *why*. \
      #box-check Every box: *claim · because · cost*. Use the template's labels and the case's nouns.

      *The five why moves* \
      #box-check *Data:* only it writes … \
      #box-check *Change:* it changes when … changes \
      #box-check *Lifecycle:* … and … succeed or fail together \
      #box-check *Characteristic:* the part + the number \
      #box-check *Cost:* hop, eventual consistency, contract, ops

      *Every arrow* \
      #box-check Does the sender need the answer now? (sync / async) \
      #box-check Who owns the data? (only the owner writes) \
      #box-check If it fails: timeout, safe retry, who hears, what is undone? \
      #box-check Who decides next? (orchestration / choreography) \
      #box-check Event = past fact, many listeners. Command = imperative, one receiver.

      *Q1 checklist* \
      #box-check Trace the happy path, *then the failure variant*. \
      #box-check Subscribe to the *success* event, not the request. \
      #box-check Adding a subscriber changes no publisher. A blocking step changes the chain. \
      #box-check No ACID across services: saga, compensate in reverse. \
      #box-check Retries need idempotency. Gateway must be the only way in.
    ],
    [
      *Q2–Q3 checklist* \
      #box-check Responsibilities = verb + noun, from the actor, workflow and event lenses. \
      #box-check Components named for the business, each with data *only it writes*. \
      #box-check Group by data and change, not by actor. \
      #box-check Logical (dashed) first; physical only when a characteristic demands it. \
      #box-check 3-Question Test: timing, users, change drivers. 2+ YES = SPLIT signal; shared lifecycle or consistency group overrules. KEEP on two components = MERGE. \
      #box-check Boundary test: one job, owns its data, change stays local, thin contract. \
      #box-check Story ownership: exactly one owner, short collaborator list. \
      #box-check Requirement = metric + threshold + conditions. Technology is never a requirement. \
      #box-check Contract: Reads, Writes, States, Rules, Failures, Consistency boundary. \
      #box-check ADR: context, options (with a rejected one), decision, *negative* consequence, fitness function. \
      #box-check L8: no best style, least-worst trade-offs; bounded contexts; Strangler to migrate.

      *L9–L10 one-liners* \
      #box-check N-1 = total − largest server. LB = same copies; gateway = different services. \
      #box-check Weighted RR for unequal servers; Least Connections for uneven requests; no sticky sessions. \
      #box-check Cache-aside: check, hit, miss → read DB → store. LRU evicts least recently used. \
      #box-check CAP per operation: CP refuses, AP serves stale.

      *Tonight* \
      #box-check Redo the self-tests you missed. Write the five moves and one ADR from memory. Sleep.
    ],
  )
]
