#import "template.typ": *
#import "diagrams.typ": *

// ---- small helpers for this guide ----
#let Y = text(font: sans, weight: "bold", size: 8.5pt, fill: c-trap)[YES]
#let N = text(font: sans, weight: "bold", size: 8.5pt, fill: c-tip)[no]
#let sig(s, color: c-bnd) = box(fill: color, radius: 3pt, inset: (x: 5pt, y: 2pt), baseline: 2pt, text(font: sans, weight: "bold", size: 8pt, fill: white, s))
#let SPLIT = sig("SPLIT")
#let KEEP = sig("KEEP", color: c-tip)
#let MERGE = sig("MERGE", color: c-sienna-ink)
#let fig(label, body) = block(breakable: false, width: 100%, above: 12pt, below: 12pt)[
  #text(font: sans, size: 8pt, weight: "bold", fill: c-muted, tracking: 0.5pt, upper(label))
  #v(2pt)
  #align(center, body)
]

#show: guide.with(
  title: "Boundary Refactoring",
  subtitle: "The 3-Question Test, KEEP / SPLIT / MERGE, lifecycle evidence, one writer, bounded contexts and over-splitting (Lab 5, L6 sizing, L7, L8)",
  accent: c-bnd,
  exam: "Q2 · Q3",
  intro: callout("Why this guide matters for the exam", c-key)[
    Q2 and Q3 hand you a situation and ask for the responsibilities, *how you componentized them and why*. The marks are in the why. This guide gives you a repeatable way to produce that why: run the *3-Question Test* to find candidate seams, then use *lifecycle, consistency and data-ownership evidence* to decide whether to *KEEP*, *SPLIT* or *MERGE*, and always name *what the choice costs*. Every case here is invented practice material (parking, pet daycare, campus events, ferries, a library, a gym, bike share, grocery delivery), not the lab's car-rental domain.
  ],
)

// denser tables: this guide has many evidence tables
#set table(inset: (x: 6pt, y: 4.5pt))
#show table: set text(size: 9.5pt)
#show table: set par(leading: 0.5em)

= The 3-Question Test

You have a component, or a candidate grouping of responsibilities, and you want to know whether it hangs together. Lab 5 gives you a quick, cheap first check. You ask three questions about the responsibilities inside the group. Each question is one of the L6 lenses pointed at a boundary.

#table(
  columns: (auto, auto, 1fr),
  table.header[Question][L6 lens][It answers YES when…],
  [*1. Different timing?*], [Event], [The responsibilities are triggered by different moments or events: at checkout vs. in a nightly batch, at entry vs. at exit, before the visit vs. during it.],
  [*2. Different users?*], [Actor], [Different actors use them: the customer vs. a staff member vs. an analyst vs. the system itself.],
  [*3. Different change drivers?*], [Process flow (workflow)], [A different business process, policy or owner would force each one to change: booking policy vs. pricing rules vs. safety protocol.],
)

Count the YES answers. Lab 5 uses a threshold of 2:

#remember[
  *0 or 1 YES → KEEP signal.* The responsibilities agree on most dimensions. \
  *2 or 3 YES → SPLIT signal.* They disagree on most dimensions, so there is probably a seam. \
  The test reads *timing (event), users (actor), change drivers (process flow)*, in that order. The threshold of 2 is a convention someone chose, not a law.
]

=== Walk-through 1: a grocery "Fulfilment" component

A grocery delivery app has one component called Fulfilment. List what it does, then fill in one column per question.

#table(
  columns: (1.3fr, 1fr, 1.1fr, 1.1fr),
  table.header[Responsibility][Users (actor)][Timing (event)][Change driver (process flow)],
  [Accept an order], [Customer], [At checkout], [Ordering rules (minimum basket, cut-off times)],
  [Pick items in the store], [Store picker], [Two hours before the delivery slot], [In-store picking process],
  [Plan driver routes], [Dispatcher (and the system)], [Nightly batch, per slot], [Routing rules (zones, van capacity)],
  table.cell(fill: c-trap.lighten(92%))[*Differ?*], table.cell(fill: c-trap.lighten(92%))[#Y customer, picker, dispatcher], table.cell(fill: c-trap.lighten(92%))[#Y checkout vs. pre-slot vs. nightly], table.cell(fill: c-trap.lighten(92%))[#Y three separate processes],
)

*3 YES → #SPLIT signal.* Each YES points at a seam: a change to routing rules should not force a retest of checkout, and the picker's tablet app does not need the customer's ordering rules.

=== Walk-through 2: a grocery "Basket" component

#table(
  columns: (1.3fr, 1fr, 1.1fr, 1.1fr),
  table.header[Responsibility][Users (actor)][Timing (event)][Change driver (process flow)],
  [Add an item to the basket], [Customer], [While shopping], [Basket rules],
  [Apply a coupon], [Customer], [While shopping], [Promotions policy (marketing)],
  table.cell(fill: c-tip.lighten(91%))[*Differ?*], table.cell(fill: c-tip.lighten(91%))[#N same customer], table.cell(fill: c-tip.lighten(91%))[#N same moment], table.cell(fill: c-tip.lighten(91%))[#Y basket rules vs. promotions],
)

*1 YES → #KEEP signal.* But note the one YES. Below the threshold is not the same as perfect: if marketing starts changing coupon rules every week, that single YES is the seam you would cut first.

#tip[
  On the exam, *name the values that differ*, not just the dimension. "Different timing: at checkout vs. a nightly batch" is evidence. "The timing is different" is an assertion. The marks follow the evidence.
]

#trap[
  *Different users only count when they bring different rules.* A reader and an editor of the same recipe in a cooking app are two actors, but the difference is a *permission rule* on one capability, not a boundary. L6 makes this point: actors help you *find* responsibilities; they do not automatically become components. Score that YES honestly, then weigh it (section 2).
]

#selftest[
  #q[Name the three questions of the 3-Question Test and the L6 lens behind each.][Different timing? (event lens) · Different users? (actor lens) · Different change drivers? (process flow / workflow lens).]
  #q[A ferry app's "Check-in" component handles *Scan a boarding pass* (terminal staff, at boarding, boarding process) and *Print a vehicle lane tag* (terminal staff, at boarding, boarding process). Count the YES answers and give the signal.][0 YES: same user (terminal staff), same timing (at boarding), same change driver (boarding process). KEEP signal.]
]

= A signal, not a verdict

The 3-Question Test *counts differences*. It never asks *what a difference costs*. That makes it a useful search tool and a poor judge.

#cards(
  ("It counts, it doesn't weigh", [A YES on timing between the start and end of one parking session counts the same as a YES between booking and accounting.]),
  ("It trusts its inputs", [The tags (who, when, why it changes) were written by a person. The test never questions them.]),
  ("It has a dial", [At threshold 1, every one-YES pair flips from KEEP to SPLIT. The business did not change; the dial did.]),
  ("It looks inside only", [It judges one group at a time. It cannot see a lifecycle cut in half or one piece of data written from two places.]),
  cols: 2,
)

#key[
  *Two instruments, two jobs.* The 3-Question Test finds *candidates* quickly. The L7 evidence (*lifecycle* and *consistency boundary*) plus *data ownership* *decides*. Use the first to know where to look and the second to know what to do. Any metric you meet later (coupling scores, cohesion scores, code churn) belongs with the first instrument.
]

=== Why the dial matters

Take two responsibilities that differ on exactly one question. At the Lab 5 threshold of 2 the signal is KEEP. Drop the threshold to 1 and it flips to SPLIT. Now ask the L7 questions: *do they move the same thing through its life? Must their changes succeed or fail together?* Those answers do not move when the dial moves. That is why the lifecycle and consistency evidence, not the count, carries the decision.

#compare(
  [The component scores 2 YES, so we split it.],
  [It scores 2 YES (users: customer vs. scheduler; timing: booking vs. cutoff), so it is a split *candidate*. But both responsibilities move the same deck reservation from Held to Confirmed or Released, and the space count must change in one transaction. So we keep them together and accept one larger component.],
)

The strong answer does all three moves: *signal → evidence → decision with a cost*. Never stop at the count.

#selftest[
  #q[Give two reasons the 3-Question Test is a heuristic rather than a law.][Any two: it counts differences without weighing their cost; it depends on tags a person wrote; the threshold is a chosen number that flips borderline cases; it looks only inside one group and cannot see a split lifecycle, a split consistency group or data written from two places.]
  #q[Which two kinds of L7 evidence decide a boundary after the test raises a signal?][Lifecycle (do they move the same thing through its states?) and the consistency boundary (must their changes succeed or fail together?).]
  #q[Rewrite this weak answer into a strong one: "Booking and Billing have 3 YES, so they're separate."][Strong form: name the values (users: pet owner vs. accounts clerk; timing: days before the visit vs. after checkout; drivers: booking policy vs. pricing rules), add the L7 evidence (separate lifecycles: Booking vs. Invoice; separate consistency groups), decide (keep separate), and name the cost (an event or call between them, and an invoice that may lag the stay briefly).]
]

= Reading the signal in context: KEEP, SPLIT, MERGE

The test always computes the signal *as if the responsibilities were in one component*. What you *do* with it depends on how they are arranged *today*. This is the most-missed idea in Lab 5.

#table(
  columns: (1.1fr, 1fr, 1fr),
  table.header[Arranged today as…][Signal SPLIT (2–3 YES)][Signal KEEP (0–1 YES)],
  [*One component* (grouped)], [#SPLIT break it up along the seams the YES answers name], [#KEEP leave it together],
  [*Two or more components* (separate)], [*Leave separate*: they are right to stay apart], [#MERGE they belong together: combine them],
)

#key[
  *A KEEP signal on two separate components means MERGE.* "Keep" describes the grouping the evidence prefers, not the current design. If two components would pass the test as one, the boundary between them is costing you something for nothing.
]

=== The decision flow

#flow([List responsibilities + tags], [Score the 3 questions as if grouped], [Read the signal against today's layout], [Check lifecycle + consistency], [Check who writes the data], [Decide + name the cost], color: c-bnd)

+ *List the responsibilities* as business verbs ("Reserve a slot", not "SlotController") with users, timing, change driver, lifecycle, consistency group and data written.
+ *Score the three questions* for the grouping you are testing. Name the differing values.
+ *Read the signal in context* with the table above: SPLIT, KEEP, MERGE or leave separate.
+ *Check the L7 evidence.* Shared lifecycle or shared consistency group pulls responsibilities together, even against a SPLIT signal. Separate, long-lived lifecycles push them apart, even with a KEEP signal (section 4).
+ *Check data ownership.* Each piece of data should have one writer (section 5).
+ *Decide and name the cost*: more contracts and hops for a split, a larger unit to change and deploy for a merge.

=== How far to split

A SPLIT signal says *there is a seam*, not *split everything*. Cut along the YES answers and stop where responsibilities share a lifecycle. If a grouping of five responsibilities scores 3 YES, the answer is often three components, not five: the pairs that move the same thing through its states stay together.

#case("Concert venue: leave separate")[
  A venue's system has two components today: *TicketSales* (fans buy seats; at on-sale time; sales rules set by the box office) and *FanPerks* (marketing awards meet-and-greet draws; after the show; perks policy). Scored as if grouped: users differ (fans vs. marketing), timing differs (on-sale vs. after the show), drivers differ (sales rules vs. perks policy). *3 YES → SPLIT signal on two separate components → leave them separate.* The L7 evidence agrees: a ticket order (Reserved → Paid → Issued) and a perk draw (Open → Drawn → Claimed) are different lifecycles, and a failed perk draw must never undo a paid ticket.
]

#selftest[
  #q[Two responsibilities sit in *separate* components today. Scored as one group, they get 1 YES. What action does the signal suggest?][MERGE. A KEEP signal (0–1 YES) on separate components means they belong together, subject to the lifecycle and consistency check.]
  #q[Two responsibilities sit in *separate* components and score 3 YES as a group. What do you do?][Leave them separate. A SPLIT signal on separate components confirms the existing boundary.]
  #q[A grouping of four responsibilities scores 3 YES. Does that mean four components? Explain.][No. The signal says there are seams, not how many. Cut along the differing dimensions and keep together any responsibilities that share a lifecycle and consistency group; often that gives two or three components.]
]

= Lifecycle and consistency overrule a split

L7 gives the rule of thumb: *one lifecycle = one consistency boundary = a right-sized component*. A lifecycle is the state machine of one thing (a reservation, a session, a claim). A consistency boundary is what must succeed or fail together. When two responsibilities move the *same* thing through its states, a boundary between them puts one state machine in two places.

=== Example: ferry deck space (SPLIT signal, KEEP decision)

A ferry operator's *DeckSpace* component does two things:

#table(
  columns: (1.3fr, 1fr, 1fr, 1fr),
  table.header[Responsibility][Users][Timing][Change driver],
  [Hold vehicle deck space], [Customer], [At booking], [Deck capacity policy],
  [Release unclaimed holds], [Scheduler], [45 min before sailing], [Deck capacity policy],
  [*Differ?*], [#Y], [#Y], [#N],
)

*2 YES → SPLIT signal.* Now the L7 evidence. Both responsibilities move the same *deck reservation* through its life:

#fig("Lifecycle: one deck reservation", statemachine(
  (("Held", 0, 0), ("Confirmed", 4.4, 0), ("Sailed", 8.8, 0), ("Released", 0, -1.7)),
  (("Held", "Confirmed", "DepositPaid", "ok"),
   ("Confirmed", "Sailed", "VesselDeparted", "ok"),
   ("Held", "Released", "CutoffPassed", "fail")),
  initial: "Held", final: ("Sailed", "Released"),
))

Both also write the *lanes remaining* count, and that count must change *in the same transaction* as the reservation's state. If holding and releasing lived in two components, the scheduler could release a hold at 45 minutes while a customer's deposit is landing, and two cars would be promised the last lane. Fixing that across a boundary needs a saga or a distributed lock.

#model[
  *Decision: KEEP* DeckSpace as one component. The test gives 2 YES (users: customer vs. scheduler; timing: booking vs. cutoff), but both responsibilities move one lifecycle (Held → Confirmed or Released) and share one consistency boundary (reservation state + lanes remaining). Splitting would put one state machine in two components and risk overselling the deck. *Cost:* DeckSpace is larger, and a change to the release job is deployed with the booking path.
]

=== The other direction: a KEEP signal with separate lifecycles

Lifecycle evidence can also push responsibilities *apart*. A gym's front desk does *Check in a member* (desk staff, during the visit, access rules) and *Log a facility incident* (desk staff, during the visit, safety policy). Only the change driver differs: *1 YES, KEEP signal*. But an incident report has its own long life (Reported → Investigated → Closed with the insurer) that can last weeks, while a visit ends in hours. Keeping them together would tie a slow, legally sensitive record to the busiest path in the gym. Here the separate lifecycle and consistency group justify a separate *Incidents* component despite the KEEP signal.

#trap[
  *Different timing inside one lifecycle is normal.* Every lifecycle has a start and an end at different times. "Opened at entry, closed at exit" is one session, not two components.
]

#selftest[
  #q[State the L7 rule of thumb for a right-sized component.][One lifecycle = one consistency boundary = a right-sized component.]
  #q[Why does the ferry example keep "hold space" and "release unclaimed holds" together despite 2 YES?][They move the same deck reservation through one lifecycle (Held → Confirmed or Released) and must update the lanes-remaining count in the same transaction. Splitting them would spread one state machine over two components and risk overselling the deck.]
  #q[Give an example where lifecycle evidence argues for a split even though the test signals KEEP.][The gym: check-in and incident logging differ only in change driver (1 YES, KEEP), but the incident report has its own long lifecycle (Reported → Investigated → Closed) and consistency group, so it gets its own component.]
]

= One writer per piece of data

The L6 boundary test asks of every component: *does it own its data? Is it the only one that writes it?* Two components writing the same field is a boundary bug, even if each one passes the 3-Question Test.

#key[
  *Every piece of data has exactly one writer.* Others may *read* it (a query, an event they listen to, or a read model built for them), or *ask* the owner to change it (a command). They never write it directly.
]

=== Example: library copy status

A library system has *Circulation* (lend and return copies) and *Holds* (patrons queue for a title). In the first draft, both write the copy's status: Circulation sets `OnLoan` and `Available`, and Holds sets `OnHoldShelf` when it sets a returned copy aside.

#fig("Before: two writers of copy status", components(
  (("Circulation", "loans, copy status", 0, 0, true), ("Holds", "queue, copy status", 6, 0, true)),
  (("Circulation", "Holds", "COPY_RETURNED", "async"),),
  w: 3.2,
))

The risk: a copy is returned, Holds marks it `OnHoldShelf`, and in the same second the desk lends it to a walk-in, so Circulation marks it `OnLoan`. Whichever write lands last wins, and the patron on the hold list is told a book is waiting that is already gone.

#fig("After: Circulation is the only writer; Holds owns only its queue", components(
  (("Circulation", "loans, copy status", 0, 0, true), ("Holds", "hold queue", 6, 0, true), ("Notification", "messages", 12, 0, true)),
  (("Circulation", "Holds", "COPY_RETURNED", "async"), ("Holds", "Notification", "HOLD_READY", "async")),
  w: 3.2,
))

When `COPY_RETURNED` arrives, Holds picks the next patron and sends Circulation the command `HoldCopy(copyId, patronId)`. Circulation checks the copy is still `Available` and changes it in its own transaction. Holds then publishes `HOLD_READY`. One writer, one place for the rule "a copy is never both on loan and on the hold shelf".

=== When two writers mean MERGE

Sometimes you cannot pick one owner, because both responsibilities must write the same data *in the same transaction*. That is a strong MERGE signal: the data, the lifecycle and the consistency boundary all say they are one component. The campus-events example in section 8 is exactly this case.

#table(
  columns: (1fr, 1.4fr),
  table.header[What you find][What it tells you],
  [Two components write one field, and the writes can happen in order], [Give it one owner. The other sends a command or reacts to an event.],
  [Two components must write one field in one transaction], [MERGE them, or you will need a saga to fake atomicity.],
  [Two components share one database table "to save time"], [Hidden coupling: neither can change the schema alone. Name an owner.],
)

#selftest[
  #q[Which boundary-test question is about data, and what is the rule?]["Does it own its data?": it should be the only component that writes that data. Others read via queries, events or a read model, or ask the owner with a command.]
  #q[In the library example, how does Holds get a copy set aside without writing copy status?][It reacts to COPY_RETURNED, picks the next patron, and sends Circulation a command (HoldCopy). Circulation checks the copy and changes the status itself.]
  #q[When is "two writers" evidence for MERGE rather than for naming one owner?][When both responsibilities must change the same data in one transaction (same consistency boundary), so no ordering of separate writes is safe.]
]

= Bounded contexts as boundary evidence

L8 borrows one idea from Domain-Driven Design: *the same word means different things in different parts of a business*, and each meaning is a natural boundary. Each meaning, with its own data and rules, is a *bounded context*. L8 links it to what you already know: a bounded context is a consistency boundary, the same idea as L6's "group by data" and L7's lifecycle.

=== Example: "Member" at a gym

#table(
  columns: (1fr, 1fr, 1fr),
  table.header[Front desk access][Billing][Class bookings],
  [Card number, photo, status (Active, Frozen, Suspended), check-in history], [Payment plan, card on file, arrears, next charge date], [Booked classes, waitlist places, no-show strikes],
  [*Question it answers:* may this person through the gate right now?], [*Question it answers:* what do they owe and when?], [*Question it answers:* do they get a spot in Thursday's spin class?],
)

Same person, three different models. One shared `Member` record serving all three would carry every field, and every billing change would risk the gate. L8 calls a forced single model the road to a *Big Ball of Mud*.

#fig("Three contexts, each with its own model of a member, linked by events", components(
  (("Billing", "plans, arrears", 0, 0, true), ("Access", "status, check-ins", 6, 0, true), ("Classes", "bookings, strikes", 12, 0, true)),
  (("Billing", "Access", "PAYMENT_OVERDUE", "async"), ("Access", "Classes", "MEMBERSHIP_FROZEN", "async")),
  w: 3.2,
))

The links are the *context map*: Access owns member status and reacts when Billing reports an overdue payment; Classes hears that a membership is frozen and cancels future bookings. Each context keeps its own member data, shares an ID, and stays in step through events (eventual consistency).

#tip[
  *How to spot a bounded context in an exam case:* find a noun the case uses in two places ("order", "booking", "member", "slot") and ask each area *what it needs to know about it* and *what rule it enforces*. If the fields and rules differ, you have two contexts and at least two candidate components. Contexts usually differ in users and change drivers too, so the 3-Question Test will agree.
]

#trap[
  - *Synonyms are not contexts.* "Client" and "customer" meaning the same thing with the same rules is a naming problem, not a boundary.
  - *A context is not always one component.* A large context can hold several components; what it must not do is share its internal model with another context.
]

#selftest[
  #q[What is a bounded context, in one sentence?][A part of the business where a word has one consistent meaning, with its own data and rules; the same word may mean something else in another context.]
  #q[Why is one shared "Member" table across access, billing and classes a problem?][It mixes three models with different data and rules, so a change for one area risks the others; it couples them through one schema and grows into a Big Ball of Mud.]
  #q[In a grocery app, "order" appears for the shopper, the store picker and the van driver. Give one field or rule each cares about.][Shopper: basket lines, price, delivery slot. Picker: pick list by aisle, substitutions. Driver: drop address, crate count, delivery window. Different data and rules → separate contexts.]
]

= Too fine-grained

L6 warns about both ends of the spectrum. *Too coarse:* one "god" component where unrelated jobs change together. *Too fine:* endless network chatter and a *distributed monolith* where nothing deploys alone. The trap in Lab 5 is that a too-fine design can *score perfectly on cohesion*.

#key[
  *Cohesion is measured inside components; cost appears between them.* A component with one responsibility always has one change driver, so a cohesion score cannot go higher no matter how much more you split. What gets worse is everything the score does not measure: hops, contracts, split lifecycles and cross-component rules.
]

=== Example: bike share split one step per component

#fig("Too fine: six components, each perfectly cohesive", components(
  (("UnlockBike", "unlock records", 0, 0, true), ("TrackRide", "GPS points", 6, 0, true), ("EndRide", "ride end records", 12, 0, true),
   ("RideReceipt", "receipts", 0, -2.2, true), ("CardCharge", "charges", 6, -2.2, true), ("RideFare", "fare results", 12, -2.2, true)),
  (("UnlockBike", "TrackRide", "RIDE_STARTED", "async"), ("EndRide", "TrackRide", "getTrack()", "sync"),
   ("EndRide", "RideFare", "getFare()", "sync"), ("RideFare", "CardCharge", "ChargeCard()", "sync"),
   ("CardCharge", "RideReceipt", "CARD_CHARGED", "async")),
  w: 3.2,
))

Every box has one change driver, so cohesion is perfect. Now look between the boxes:

- *One lifecycle is in three places.* A ride (Started → Ended → Paid) is created in UnlockBike, followed in TrackRide and finished in EndRide. The rule "a rider with an unpaid ride cannot unlock another bike" now spans three components.
- *A chain of synchronous calls.* Ending a ride waits on TrackRide, RideFare and CardCharge in a row. Availability multiplies: if each is up 99.5% of the time, the chain is up about 98.5%.
- *Long collaborator list.* The story "Take a ride" touches all six. L6 flags a story with a long collaborator list as a sign of sizing gone wrong.
- *Nothing deploys alone.* Adding a field to the ride means changing three services in lock-step: a distributed monolith.

#fig("Right-sized: the ride lifecycle in one place", components(
  (("Rides", "rides, GPS tracks", 0, 0, true), ("Pricing", "fare rules", 6, 0, true),
   ("Payments", "charges", 0, -2.2, true), ("Notification", "receipts", 6, -2.2, true)),
  (("Rides", "Pricing", "getFare()", "sync"), ("Rides", "Payments", "RIDE_ENDED", "async"),
   ("Payments", "Notification", "PAYMENT_CAPTURED", "async")),
  w: 3.2,
))

Rides owns the whole ride lifecycle (unlock, track, end). Pricing stays separate because fare rules change on a different driver (weekend promotions set by marketing). Payments stays separate because a charge has its own consistency boundary and must fail without corrupting the ride.

#tip[
  *A middle path: logical vs. physical boundaries.* If the team is small, keep the boundaries in code as modules inside one deployable (a modular monolith; dashed boxes in the diagrams) and make them separate deployables (solid boxes) only when change rate, load or failure isolation demand it. You keep the design clarity without paying network costs.
]

#selftest[
  #q[How can a design be too fine-grained even though every component scores perfect cohesion?][Cohesion only looks inside components. Over-splitting raises costs between them: more hops and contracts, chains of sync calls, one lifecycle spread across several components, rules that can no longer be enforced in one transaction, and a distributed monolith.]
  #q[Give two L6 smells of "too fine".][Any two: endless network chatter; a distributed monolith where nothing deploys alone; a simple user story with a long collaborator list; one lifecycle or consistency group split across components.]
]

= Worked examples

Each example runs the full method and ends with an exam-style answer: *Component · Owns · Why together or separate · Cost*.

#tip[
  *Use the same skeleton on Q2 and Q3:* signal (with the values) → lifecycle and consistency evidence → data owner → decision → cost. That covers the Change, Lifecycle, Data and Cost "why" moves in a few sentences. Add a Characteristic (availability, latency) when the case gives one.
]

=== Example A: parking garage sessions (ends KEEP)

#case("City parking garage")[
  A garage uses plate cameras and an app. *Sessions* opens a session at entry, lets the driver extend it from the app, and closes it at the exit gate. A developer proposes splitting it into *EntryGate* and *ExitGate* "because they run at different times, on different hardware."
]

#table(
  columns: (1.25fr, 0.8fr, 0.9fr, 1fr, 0.9fr, 1fr),
  table.header[Responsibility][Users][Timing][Change driver][Lifecycle][Consistency group],
  [Start a session], [Driver], [At entry], [Session rules], [Parking session], [Session record],
  [Extend a session], [Driver], [During the stay], [Session rules], [Parking session], [Session record],
  [End a session], [Driver], [At exit], [Session rules], [Parking session], [Session record],
  [*Differ?*], [#N], [#Y], [#N], [one], [one],
)

*Signal:* 1 YES (timing: entry vs. during vs. exit) → #KEEP on a component that is grouped today, so leave it together.

*Evidence:* all three move one session through Active → Extended → Ended, and the end time, status and fee basis must commit together, because the barrier lifts on that commit. The proposed split would give each gate half a session:

#fig("Proposed split (rejected): one session, two owners", components(
  (("EntryGate", "session starts", 0, 0, true), ("ExitGate", "session ends", 6, 0, true), ("Pricing", "rate tables", 12, 0, true)),
  (("EntryGate", "ExitGate", "SESSION_OPENED", "async"), ("ExitGate", "Pricing", "getFee()", "sync")),
  w: 3.2,
))

If `SESSION_OPENED` is delayed, ExitGate meets a car it has never heard of and the barrier stays down. Both gates would also write session status: two writers.

#fig("Kept: Sessions owns the whole lifecycle", components(
  (("Sessions", "parking sessions", 0, 0, true), ("Pricing", "rate tables", 6, 0, true), ("Payments", "charges", 0, -2.2, true)),
  (("Sessions", "Pricing", "getFee()", "sync"), ("Sessions", "Payments", "ChargeFee()", "sync")),
  w: 3.2,
))

Pricing is separate (rates change weekly with stadium events, a different driver owned by revenue staff). Sessions calls Pricing synchronously at the exit because the gate cannot lift until the fee is known, then asks Payments to charge.

#model(title: "Model answer · KEEP")[
  *Component:* Sessions. *Owns:* parking sessions (status, times, plate). *Why together:* the 3-Question Test gives 1 YES, timing only (entry vs. during vs. exit); same driver, same session rules. All three responsibilities move one lifecycle (Active → Extended → Ended) and share one consistency boundary (status + end time commit before the barrier lifts). Different timing inside one lifecycle is the normal start and end of that lifecycle, not a seam. Splitting by gate would make two writers of session status and leave the exit dependent on an event arriving in time. *Cost:* entry and exit logic deploy together, and one service must scale for both gates at rush hour.
]

=== Example B: pet daycare (ends SPLIT)

#case("Neighbourhood pet daycare")[
  One *StayManager* component does everything: owners book days, staff check pets in and out, staff log feeding and medication during the day, and an invoice goes out after checkout. A vaccination-rule change last month forced a retest of invoicing, and the care-log screen was down for an hour because a billing deploy failed.
]

#table(
  columns: (1.2fr, 0.85fr, 0.95fr, 1fr, 0.85fr, 1fr),
  table.header[Responsibility][Users][Timing][Change driver][Lifecycle][Consistency group],
  [Book a day], [Pet owner], [Days before], [Booking policy], [Booking], [Booking + capacity],
  [Check a pet in], [Staff], [At drop-off], [Stay process], [Stay], [Stay + kennel],
  [Check a pet out], [Staff], [At pick-up], [Stay process], [Stay], [Stay + kennel],
  [Log feeding, meds], [Staff], [During the day], [Care protocol], [none (a log)], [Dose record],
  [Invoice the stay], [Accounts], [After pick-up], [Pricing rules], [Invoice], [Invoice],
  [*Differ?*], [#Y], [#Y], [#Y], [four], [four],
)

*Signal:* 3 YES on one grouped component → #SPLIT. *How far?* Cut along the lifecycles. Check-in and check-out stay together: same users, same driver, one *Stay* lifecycle (InCare → PickedUp), one consistency group (stay + kennel assignment). Booking has its own lifecycle (Requested → Confirmed → Cancelled or Fulfilled). Invoicing has its own. The care log has a different driver and its own consistency rule (a dose is never recorded without the time and staff ID).

#fig("Before: one component, four reasons to change", components(
  (("StayManager", "all four data sets", 0, 0, true), ("Notification", "messages", 6, 0, true)),
  (("StayManager", "Notification", "STAY_UPDATED", "async"),),
  w: 3.2,
))

#fig("After: split along the lifecycles", components(
  (("Bookings", "bookings, capacity", 0, 0, true), ("Stays", "stays, kennels", 6, 0, true), ("Billing", "invoices", 12, 0, true),
   ("CareLog", "feeding, meds", 6, -2.2, true)),
  (("Bookings", "Stays", "BOOKING_CONFIRMED", "async"), ("Stays", "Billing", "STAY_ENDED", "async"),
   ("Stays", "CareLog", "PET_CHECKED_IN", "async")),
  w: 3.2,
))

Check the result: Stays + CareLog scored together give 2 YES (timing and driver) and different consistency groups, so they stay apart. Bookings + Stays give 3 YES. No pair would pass as one, so there is nothing to merge back.

#model(title: "Model answer · SPLIT")[
  *Components:* Bookings (bookings, daily capacity) · Stays (stays, kennel assignment) · CareLog (feeding and medication records) · Billing (invoices). *Why split:* StayManager scores 3 YES: users (owner, staff, accounts), timing (days before, drop-off, during, after pick-up) and change drivers (booking policy, stay process, care protocol, pricing). The seams follow the lifecycles: Booking, Stay and Invoice are separate state machines, so a vaccine-rule change touches only Bookings and a billing failure cannot take down the care log. *Kept together:* check-in and check-out, because they move one Stay lifecycle and commit kennel assignment together. *Cost:* four contracts and events to maintain; an invoice appears a moment after pick-up (eventual consistency); four things to deploy and monitor for a small business (a modular monolith is a cheaper first step).
]

=== Example C: campus event sign-ups (ends MERGE)

#block(breakable: false)[#case("Campus events office")[
  Students sign up for limited-seat workshops. Two components were built by two student developers: *Registration* (register for a workshop, cancel a registration) and *Waitlist* (join the waitlist when full, leave it). When someone cancels, Registration publishes `SEAT_FREED` and Waitlist promotes the next student. Both components keep a `seats_remaining` count. Last term, two students were both told they had the final seat.
]]

#table(
  columns: (1.2fr, 0.75fr, 1fr, 1fr, 0.9fr, 1fr),
  table.header[Responsibility][Users][Timing][Change driver][Lifecycle][Consistency group],
  [Register], [Student], [Seats open], [Seat policy], [Seat claim], [Seat set],
  [Cancel registration], [Student], [Before event], [Seat policy], [Seat claim], [Seat set],
  [Join waitlist], [Student], [When full], [Seat policy], [Seat claim], [Seat set],
  [Leave waitlist], [Student], [Any time], [Seat policy], [Seat claim], [Seat set],
  [*Differ?*], [#N], [#Y], [#N], [one], [one],
)

"Seat policy" is set by the events office; the "seat set" is the seat count, registration list and queue together.

*Signal:* scored as one group, 1 YES (timing) → KEEP signal on two *separate* components → #MERGE.

*Evidence:* one lifecycle, a student's *seat claim* (Waitlisted → Registered → Cancelled, or Waitlisted → Withdrawn). One consistency boundary: when a student cancels, the seat count, the registration list and the queue must change in one transaction, or the seat is double-promised (what happened last term) or sits empty. And two components write `seats_remaining`: two writers of one value that must change atomically, which section 5 says means merge.

#fig("Before: one seat count, two writers, an event in the gap", components(
  (("Registration", "list + seat count", 0, 0, true), ("Waitlist", "queue + seat count", 6, 0, true), ("Notification", "emails", 12, 0, true)),
  (("Registration", "Waitlist", "SEAT_FREED", "async"), ("Waitlist", "Notification", "STUDENT_PROMOTED", "async")),
  w: 3.2,
))

#fig("After: one Attendance component owns the seat claim lifecycle", components(
  (("Attendance", "seats, list, queue", 0, 0, true), ("Notification", "emails", 6, 0, true)),
  (("Attendance", "Notification", "STUDENT_PROMOTED", "async"),),
  w: 3.2,
))

#model(title: "Model answer · MERGE")[
  *Component:* Attendance. *Owns:* seat count, registrations and the waitlist for each workshop. *Why merge:* scored as one group, Registration and Waitlist give only 1 YES (timing); same users (students) and same change driver (the events office's seat policy). They are separate today, so a KEEP signal means MERGE. The L7 evidence agrees: they move one lifecycle (the seat claim) and share one consistency boundary (cancel + promote must commit together). Today both write the seat count and rely on `SEAT_FREED` arriving in time, which is how the last seat was promised twice. *Cost:* one larger component; waitlist features can no longer ship on their own, and a bug there can affect registration. Acceptable because they always change together.
]


#selftest[
  #q[In Example A, the developer says "entry and exit run at different times on different hardware, so split." Give the two-sentence rebuttal.][Different timing is only 1 YES, and both gates move one parking session through one lifecycle with one consistency boundary (status and end time commit before the barrier lifts). Splitting would create two writers of session status and make the exit depend on an event arriving in time.]
  #q[In Example B, why are check-in and check-out kept together while care logging is separated?][Check-in and check-out share users, change driver, one Stay lifecycle and one consistency group. Care logging has a different change driver (care protocol), a different timing and its own consistency rule, giving 2 YES against Stays.]
  #q[A clinic-booking design has *Appointments* and *Reminders* as separate components. Reminders: system, 24 h before, communication rules. Appointments: patient, at booking, scheduling policy. Decide and justify.][Scored together: users differ (patient vs. system), timing differs (booking vs. 24 h before), drivers differ (scheduling vs. communication) → 3 YES, SPLIT signal on separate components → leave separate. Different lifecycles (appointment vs. message delivery) and a failed reminder must never cancel an appointment. Cost: an event (APPOINTMENT_BOOKED) between them and reminders that are eventually consistent.]
]

#summary[
  #table(
    columns: (auto, 1fr),
    table.header[Idea][What to write on the exam],
    [*3-Question Test*], [Timing (event) · Users (actor) · Change drivers (process flow). Count YES with values named. 2–3 = SPLIT signal, 0–1 = KEEP signal. Threshold is a chosen dial.],
    [*Signal, not verdict*], [It counts differences without weighing them, trusts hand-written tags, and looks inside one group only. It finds candidates; evidence decides.],
    [*Read in context*], [Signal is computed as if grouped. Grouped + SPLIT = split · grouped + KEEP = keep · separate + KEEP = *MERGE* · separate + SPLIT = leave separate.],
    [*Lifecycle overrules*], [One lifecycle = one consistency boundary = right-sized. Shared lifecycle or atomic change keeps things together despite a SPLIT signal. A separate long-lived lifecycle can justify a split despite a KEEP signal.],
    [*One writer*], [Each piece of data has one writer. Others read (query, event, read model) or command the owner. Two writers in one transaction → merge.],
    [*Bounded contexts*], [Same word, different data and rules ("member" at the desk, in billing, in classes) → separate models linked by IDs and events. Not synonyms; a context may hold several components.],
    [*Too fine*], [Cohesion is measured inside; cost is between. Smells: chatter, chains of sync calls, split lifecycles, long collaborator lists, distributed monolith. Middle path: modular monolith (logical boundaries first).],
    [*How far to split*], [Cut along the YES seams and the lifecycles; keep pairs that share a lifecycle and consistency group.],
    [*Answer skeleton*], [Component · Owns · Why (signal with values → lifecycle/consistency → data owner) · Cost.],
  )
]
