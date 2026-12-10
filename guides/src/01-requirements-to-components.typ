#import "template.typ": *
#import "diagrams.typ": *
#import "@preview/cetz:0.4.2"

// the inside / on-the-line / outside picture of one component boundary (drawn only in this guide)
#let boundary-picture() = cetz.canvas(length: 1cm, {
  import cetz.draw: *
  let f = ("Avenir Next", "Helvetica Neue", "Helvetica")
  let m = ("JetBrainsMono NF", "Menlo", "DejaVu Sans Mono")
  rect((0, 0), (6.2, 3.4), fill: wada-drab.lighten(85%), stroke: (paint: c-drab-ink, thickness: 1pt, dash: "dashed"), radius: 0.12)
  content((2.6, 3.05), text(font: f, size: 8.5pt, weight: "bold", fill: c-ink)[Trips component])
  content((0.25, 2.55), anchor: "west", text(font: f, size: 7pt, fill: c-muted)[INSIDE: owned and hidden])
  let inside = ("trip records and status", "rule: one open trip per rider", "rule: over 3 h adds a fee", "trip duration and distance")
  for (i, t) in inside.enumerate() {
    content((0.35, 2.1 - i * 0.48), anchor: "west", text(font: f, size: 7.5pt, fill: c-ink)[• #t])
  }
  let pills = (("startTrip()", "API"), ("endTrip()", "API"), ("TRIP_ENDED", "event"))
  for (i, (p, kind)) in pills.enumerate() {
    let y = 2.6 - i * 0.95
    let col = if kind == "event" { c-turq-deep } else { wada-sienna }
    rect((5.15, y - 0.24), (7.25, y + 0.24), fill: white, stroke: 0.9pt + col, radius: 0.22)
    content((6.2, y), text(font: m, size: 7pt, weight: "bold", fill: col, p))
  }
  content((6.2, 3.62), text(font: f, size: 7pt, fill: c-muted)[ON THE LINE: the contract])
  let outside = ("Rider app", "Ops dashboard", "Billing")
  for (i, o) in outside.enumerate() {
    let y = 2.6 - i * 0.95
    rect((8.9, y - 0.28), (11.3, y + 0.28), fill: wada-turquoise.lighten(50%), stroke: 0.8pt + c-turq-deep, radius: 0.08)
    content((10.1, y), text(font: f, size: 7.5pt, weight: "bold", fill: c-ink, o))
  }
  line((8.9, 2.6), (7.3, 2.6), stroke: 0.9pt + wada-sienna, mark: (end: "stealth", fill: wada-sienna, scale: 0.55))
  line((8.9, 1.65), (7.3, 1.65), stroke: 0.9pt + wada-sienna, mark: (end: "stealth", fill: wada-sienna, scale: 0.55))
  line((7.3, 0.7), (8.9, 0.7), stroke: (paint: c-turq-deep, thickness: 0.9pt, dash: "dashed"), mark: (end: "stealth", fill: c-turq-deep, scale: 0.55))
  content((10.1, 3.62), text(font: f, size: 7pt, fill: c-muted)[OUTSIDE: everyone else])
  // the leak: Billing reaching past the contract into the table
  line((8.9, 0.5), (4.4, 0.18), stroke: (paint: c-peach-ink, thickness: 0.9pt, dash: "dotted"), mark: (end: "stealth", fill: c-peach-ink, scale: 0.55))
  content((11.3, -0.3), anchor: "east", text(font: f, size: 6.8pt, fill: c-peach-ink)[✗ Billing runs "one quick query" on the trips table: a leak])
})

#show: guide.with(
  title: "Requirements to Components",
  subtitle: "The L6 pipeline: measurable requirements, the -ilities, three lenses, grouping by data and change, boundaries, granularity, story ownership, tactics and ADRs",
  accent: c-req,
  exam: "Q2 · Q3",
  intro: callout("What the exam asks for", c-key)[
    Questions 2 and 3 give you a situation and ask: *what are the responsibilities, how did you componentize it, and why?* The marks are in the *why*. This is the L6 toolkit for that answer: find responsibilities, group them by *data* and *change*, size and check them, and tie each choice to a *measurable characteristic* and a named *cost*.
  ],
)

// this guide is dense with tables: a slightly smaller body keeps it to 16 pages
#set text(size: 10pt)
#show table: set text(size: 9.3pt)

= The five-step pipeline

#pipeline(1)

Stakeholders never ask for an architecture. They say "I hate waiting at the bike dock" or "the app can't crash on concert night." L6 is the route from that kind of sentence to a design you can build and defend. Each step *produces* something the next one uses.

#table(
  columns: (auto, 1fr, auto),
  table.header[Step][What you do][What it produces],
  [*1 Gather*], [Collect user needs: interviews, as-is / to-be, the system proposal (SYS210).], [User requirements],
  [*2 Translate*], [Turn concerns into -ilities and pin each one to a number.], [Measurable requirements],
  [*3 Decompose*], [Find → Group → Size → Validate.], [Component list v1 + story map],
  [*4 Decide*], [Pick tactics, weigh trade-offs, write it down.], [Tactics + ADRs],
  [*5 Iterate*], [Feed real evidence back in; change only what it touches.], [New or superseding ADR],
)

#key[
  *The pipeline is a loop, not a line.* Iterate feeds back into Translate. More than half of system failures trace back to requirements, not code, and requirements are cheapest to fix early, so you go round in small batches.
]

Step 3 is the heart of the exam. Its four moves each have an output; if you cannot name the output, you skipped the move.

#flow[*Find* → responsibilities][*Group* → candidate components][*Size* → right-sized components][*Validate* → component list v1]

#tip[
  A thin Q2/Q3 answer? Walk the four moves out loud: "I found these responsibilities with the event lens… grouped them by the data they write… split X because it fails differently… checked every story has one owner."
]

= From need to technology: the ladder

#pipeline(2)

One need can be followed down five levels. Each is a *different kind of thing*, and only one is testable.

#table(
  columns: (auto, 1fr, auto),
  table.header[Level][Bike-share example][Kind of thing],
  [*1 Need*], [“Unlocking a bike should feel instant.”], [Stakeholder's words],
  [*2 Requirement*], [p95 unlock confirmation < 1.5 s at 800 concurrent unlocks, 7–9 a.m. commute], [Testable: pass/fail],
  [*3 Characteristic*], [Performance, scalability], [The -ility],
  [*4 Tactic*], [Keep live dock status in memory; scale the unlock path out], [A design move],
  [*5 Technology*], [A specific cache product or cloud scaling feature], [A product choice],
)

#trap[
  Writing a technology or tactic as a requirement: "The system shall use a message queue" or "use two database replicas." That skips the reasoning. The requirement says *what must be true* (a number); the ADR says *how*, and why that how beat the alternatives. Project Part 1 banned products from the driver table for this reason.
]

#selftest[
  #q[Name the five pipeline steps and the four moves inside Decompose, with the output of each move.][Gather, Translate, Decompose, Decide, Iterate. Find → responsibilities; Group → candidate components; Size → right-sized components; Validate → component list v1 + story map.]
  #q[Order and label: "use a CDN", "pages should load quickly on phones", "p95 page load < 3 s on 4G", "performance", "serve static files from edge locations".][Need (load quickly) → requirement (p95 < 3 s on 4G) → characteristic (performance) → tactic (edge static files) → technology (a CDN).]
  #q[A teammate writes "Use two database replicas" as a requirement. Fix it.][It is a tactic. Write a target ("99.9% monthly uptime for booking") and put replication in an ADR as one option.]
]

= Writing a measurable requirement

"Fast", "reliable", "secure" and "scalable" name characteristics. Nobody can test them, so they are not requirements yet.

#remember[
  *Requirement = metric + threshold + conditions.* \
  _Metric_: what you measure (p95 response time, uptime %, bookings lost, time to release). \
  _Threshold_: the pass/fail line (< 2 s, ≥ 99.9%, zero, ≤ 1 sprint). \
  _Conditions_: when and where it must hold (at 3× normal load, 5–9 p.m., on 4G, first hour of sales).
]

Students drop the *conditions*, and they matter most: "p95 < 2 s" is easy at 3 a.m. with ten users. The test: *could a tester write a pass/fail script from this sentence alone?* Use percentiles, not averages; *p95* means 95% of requests are faster than the threshold, and an average hides the slow tail users actually feel.

=== Worked example: a gym chain's stakeholders

One concern usually gives *several* characteristics. Translation is not finished until each has a number.

#table(
  columns: (1.2fr, auto, 0.9fr, 1.7fr),
  table.header[They said][Concern][Characteristics][Measurable requirement],
  [“Booking a 6 a.m. spin class must not lag.”], [User satisfaction], [Performance, scalability], [p95 booking confirmation < 1 s at 1,500 concurrent members, 5:45–6:15 a.m.],
  [“We can't be down in January.”], [Revenue], [Availability, fault tolerance], [99.95% uptime for sign-up and booking, Jan 1–31; a payment outage never blocks class booking],
  [“Referral program out before spring.”], [Time to market], [Deployability, modifiability], [Live by Mar 1; released without redeploying billing or booking],
  [“Health questionnaires stay private.”], [Trust, compliance], [Security, privacy], [Encrypted at rest and in transit; readable only by member and assigned trainer; 100% of reads logged],
  [“We're buying a yoga chain; members should just appear.”], [Competitive advantage (M&A)], [Interoperability], [All acquired members imported within 90 days; schedules synced via API, no re-keying],
)

#selftest[
  #q[Label metric, threshold and conditions in: "p95 search < 2 s for 2,000 concurrent users during registration week."][Metric: p95 search response time. Threshold: < 2 s. Conditions: 2,000 concurrent users, registration week.]
  #q[Rewrite "Parking payments should always work" as a measurable requirement.][e.g. "99.9% of parking payments succeed, 7 a.m.–7 p.m. weekdays, at up to 600 payments/minute." Any answer with all three parts.]
  #q[A ferry operator says "Launch online booking before summer." Give the concern, two characteristics and one requirement.][Time to market; deployability and modifiability (or testability); "Online booking live by May 15; changes release weekly without a full-system release."]
]

= The -ilities and their confusable pairs

Stakeholders say *user satisfaction*, *time to market*, *competitive advantage*, *mergers*, *trust*. Architects hear -ilities. You are the translator. Each -ility answers one plain question, and the marks are lost on pairs that sound alike.

#table(
  columns: (0.9fr, 1fr, 1fr, 1.5fr),
  table.header[Pair][A asks…][B asks…][How to tell them apart],
  [*Performance* vs *Scalability*], [How fast does it respond?], [Can it handle much more load?], [Fast for one user is not fast for 2,000. Scalability = keeping the speed as load grows (and scaling back down).],
  [*Availability* vs *Reliability*], [Is it up and reachable?], [Does it give correct results, without losing work?], ["Up" is not "correct." A site can answer every request and still sell one seat twice.],
  [*Fault tolerance* vs *Resilience*], [Does it keep working while a part fails?], [Can it recover, or degrade gracefully?], [Survive the failure unnoticed vs bounce back after it.],
  [*Security* vs *Privacy*], [Can we protect data and control access?], [Who *may* see personal data, and why?], [Security is the lock; privacy is the policy the lock enforces.],
  [*Modifiability* vs *Deployability*], [How easily can the code change?], [Can we release safely and often?], [Changing the code vs shipping the change.],
  [*Deployability* vs *Agility*], [Can the system release often?], [How fast can the *organisation* respond?], [Release mechanics vs business speed. Testability supports both.],
  [*Interoperability* vs *Modifiability*], [Can it work with other systems?], [Can we change our own system?], [Talking outward vs changing inward.],
)

#trap[
  A classic distractor describes one -ility and names its pair: "the app stays up but shows yesterday's prices, an availability problem." It is *up*, so availability is fine; the failure is reliability (data accuracy).
]

#selftest[
  #q[A ticket site answers every request during a sale but sells a seat twice. Which -ility failed and which did not?][Reliability failed; availability did not (it stayed up).]
  #q[Fault tolerance vs resilience: one bike-share example of each.][Fault tolerance: a dock controller fails and riders unlock at the next dock unnoticed. Resilience: the trip service crashes and recovers open trips within 5 minutes.]
  #q[“Search is fast in testing but slow on registration morning.” Which characteristic?][Scalability (performance at peak load).]
]

= Explicit vs implicit characteristics

*Explicit* characteristics are stated ("handle 3,000 users"). *Implicit* ones nobody says, because stakeholders assume them: bookings are never lost, health data is private, the busiest minute is far busier than the average one.

#key[
  *Hypothesise, then validate.* Domain knowledge tells you which questions to ask, not which facts to assume. An implicit characteristic becomes a requirement only after evidence confirms it, and then it gets a number like any other.
]

#case("Campus concert tickets")[
  *Explicit:* "We sell 2,000 tickets for the spring concert over two weeks." \
  *Hypothesis:* nobody buys evenly. Most seats go in the first 10 minutes after noon on opening day, with up to 8,000 students trying at once, and selling a seat twice would be a disaster. \
  *Validate with:* last year's sales by minute, student-union complaint emails, opening-day traffic. \
  *If confirmed:* *scalability/performance* (p95 checkout < 2 s at 8,000 concurrent students, 12:00–12:15) · *reliability* (zero seats sold twice) · *availability* (a waiting line, never a crash, for the whole window).
]

#trap[
  Two opposite mistakes: designing only for the stated average ("2,000 over two weeks" is one sale every 10 minutes), and treating a hunch as fact and over-building. The course wants *hypothesis + the evidence that would confirm it* (Project Part 1's synthesis asked exactly that).
]

#selftest[
  #q[A pet daycare wants "an app where owners book drop-off days." Name one implicit characteristic and the evidence that would confirm it.][e.g. privacy of vaccination records (confirm: records kept, local rules) or a Sunday-evening peak (confirm: bookings by hour).]
  #q[What turns an implicit characteristic into a requirement?][Evidence that confirms the hypothesis, then metric + threshold + conditions.]
]

= Finding responsibilities: the three lenses

#pipeline(3)

Move 1 (*Find*) lists what the system must do: *responsibilities*, not components yet. Each lens reads the requirements differently and catches what the others miss.

#cards(
  ([Actor / Action], [*Who acts?* Roles, then their actions. Best for user-facing systems and early analysis.]),
  ([Event], [*What happens, and who cares?* Past-tense facts. Best for hand-offs, state changes, async, loose coupling.]),
  ([Workflow], [*What stages does the process pass through?* Best when the business thinks in processes.]),
  color: c-req,
)

#case("City bike-share")[
  Riders buy a pass or pay per ride, unlock a bike at a dock with the app, ride, and return it to any dock. Fares depend on pass type and ride length. A crew moves bikes from full docks to empty ones. Mechanics repair bikes riders report as broken.
]

#table(
  columns: (auto, 1fr),
  table.header[Lens][What it finds in the bike-share],
  [*Actor / Action*], [*Rider:* buy a pass, unlock a bike, end a trip, report a broken bike, view receipts. *Crew:* see dock fill levels, move bikes. *Mechanic:* take a repair job, mark a bike repaired.],
  [*Event*], [`PASS_PURCHASED` (Membership → Trips may allow unlocks) · `BIKE_UNLOCKED` (Fleet → Trips starts the clock) · `TRIP_ENDED` (Trips → Billing prices it) · `FAULT_REPORTED` (Fleet → Maintenance opens a job) · `PAYMENT_CAPTURED` (Billing → Notifications sends a receipt)],
  [*Workflow*], [Trip: join → unlock → ride → return → price and charge → receipt. Repair: reported → job opened → repaired → back in service.],
)

All three lenses agree that *a trip* (start, end, duration) is a real responsibility, and that *pricing and charging* comes after it. The workflow lens adds that trips and repairs are separate processes with separate timing. *Agreement between lenses is evidence* for a boundary.

#remember[
  *People → actor lens. Things happening → event lens. Process stages → workflow lens.* Use all three. Name responsibilities as *business verbs* ("Price a trip", "Open a repair job"), not technical parts ("TripController", "PaymentDB"). Events are past-tense facts (`TRIP_ENDED`); "EndTrip" is a command.
]

#selftest[
  #q[Which lens finds where components should talk asynchronously, and what does it ask?][The event lens: what significant things happen, and who cares when they happen?]
  #q[Rewrite as business-verb responsibilities (a library): "ReservationController", "FineCalculator", "EmailService".][Place a hold on a book; Calculate an overdue fine; Tell a member their hold is ready.]
  #q[What does it mean when two lenses point to the same boundary?][Stronger evidence that the boundary is sensible.]
]

= Group by data and change, not by actor

Move 2 (*Group*) draws boundaries around responsibilities. The question is not "who clicks the button?"

#remember[
  *What data does this responsibility write, and what changes with it?* Keep together what shares data and changes together. Separate what changes, scales or fails differently, or what only needs to *hear* that something happened (an event).
]

#grid(
  columns: (1fr, 1fr),
  column-gutter: 10pt,
  block(width: 100%, inset: 9pt, radius: 4pt, fill: c-trap.lighten(93%))[
    #text(font: sans, weight: "bold", size: 8.5pt, fill: c-trap)[✗ GROUPED BY ACTOR]
    #set text(size: 9pt)
    - *Rider svc:* buy pass, unlock, end trip, report broken bike
    - *Crew svc:* see docks, move bikes
    - *Mechanic svc:* repair jobs, mark repaired
    All three write *bike status*: a shared table, and every bike-status rule change ripples through three services.
  ],
  block(width: 100%, inset: 9pt, radius: 4pt, fill: c-tip.lighten(91%))[
    #text(font: sans, weight: "bold", size: 8.5pt, fill: c-tip)[✓ GROUPED BY DATA AND CHANGE]
    #set text(size: 9pt)
    *Membership* (passes) · *Trips* (trip records) · *Fleet & Docks* (bike and dock status: unlock, return, faults, moves) · *Billing* (fares, charges) · *Maintenance* (repair jobs) · *Notifications* (messages). \
    Each owns one kind of data. Riders, crew and mechanics use all of them through contracts.
  ],
)

#key[
  *Roles are authorization rules, not boundaries.* "Rider vs crew vs mechanic" usually means different *permissions* on the same data. Different users justify a split only when they bring different rules, security needs or timing (Lab 5's "different users?" question).
]

=== Writing the "why": the five moves

#table(
  columns: (auto, auto, 1fr),
  table.header[Move][Ask][Bike-share example],
  [*Data*], [Who owns and writes it?], [Fleet & Docks is the only writer of bike status.],
  [*Change*], [What drives change?], [Fares change with each council pricing decision; trip rules almost never.],
  [*Lifecycle*], [Which states must stay consistent?], [Unlock and "bike in use" change together, so both live in Fleet & Docks.],
  [*Characteristic*], [Which -ility, with a number?], [A payment outage must not stop riders ending trips (99.9% trip-end success, 7–9 a.m.).],
  [*Cost*], [What does it cost?], [Billing hears `TRIP_ENDED`, so a charge lags seconds behind (eventual consistency).],
)

#model[
  *Billing* owns fares and charges and is their only writer (*Data*). It is separate from *Trips* because fare rules change with every council pricing decision while trip rules are stable (*Change*), and because a payment-provider outage must never stop a rider ending a trip: 99.9% trip-end success in the 7–9 a.m. peak (*Characteristic*). The *cost*: Billing reacts to `TRIP_ENDED`, so the charge appears seconds later, and we must handle a charge that fails after the trip has closed.
]

#selftest[
  #q[A clinic booking design has "Patient Service, Staff Service, Admin Service." What is wrong, in one sentence?][It groups by actor: all three write appointment data, so a shared table and rippling changes.]
  #q[State the grouping rule of thumb, and the five "why" moves.][Keep together what shares data and changes together; separate what changes, scales or fails differently. Data, Change, Lifecycle, Characteristic, Cost.]
]

= Boundaries: inside, contract, outside

A boundary decides what is *inside* a component, what is *outside*, and the *only ways across*. Inside, the data and rules are owned and hidden. On the line, the *contract* (a few operations and events) is the only way in or out, so keep it small and stable. Outside, everyone else uses the contract, never the internals: change the inside freely, the contract carefully.

#align(center, boundary-picture())

#trap[
  *A leak:* Billing reads the trips table directly "because it's faster." Now a change to Trips' schema can break Billing, and Trips no longer controls what its data means. Billing should use `TRIP_ENDED` or a Trips query.
]

=== Logical vs physical boundaries

#table(
  columns: (auto, 1fr, 1fr),
  table.header[][Logical (dashed box)][Physical (solid box)],
  [*What it is*], [A module with an interface inside one deployable], [Its own process and own database],
  [*Crossing*], [In-memory call: cheap], [Network call: latency, partial failure, security],
  [*Gives you*], [Clear ownership; cheap to move], [Independent deploy, scale and failure],
  [*Contract*], [Same operations and events], [Same operations and events],
)

#key[
  *Draw logical lines first. Make one physical only when a characteristic demands it:* independent deployment, scaling or failure. The contract stays the same; only the cost of crossing it changes.
]

Bike-share v1: Billing is physical because it holds card data (security scope) and must fail without taking trips down. The rest are logical modules in one deployable.

#align(center, components(
  (
    ("Membership", "passes", 0, 0, false),
    ("Trips", "trip records", 5.4, 0, false),
    ("Fleet & Docks", "bikes, docks", 10.8, 0, false),
    ("Notifications", "messages", 0, -2.3, false),
    ("Billing", "fares, charges", 5.4, -2.3, true),
    ("Maintenance", "repair jobs", 10.8, -2.3, false),
  ),
  (
    ("Trips", "Membership", "checkPass()", "sync"),
    ("Trips", "Fleet & Docks", "unlockBike()", "sync"),
    ("Trips", "Billing", "TRIP_ENDED", "async"),
    ("Fleet & Docks", "Maintenance", "FAULT_REPORTED", "async"),
    ("Billing", "Notifications", "PAYMENT_CAPTURED", "async"),
  ),
  w: 2.7,
  scale: 0.95,
))
#align(center, text(font: sans, size: 7.5pt, fill: c-muted)[dashed box = logical module · solid box = physical (own process + DB) · solid arrow = sync call · dashed arrow = async event])

#trap[
  In L6 a *dashed box* is a logical boundary. In L7 a *dashed arrow* is an asynchronous message. Different elements, different meanings.
]

#selftest[
  #q[Name the three zones of a boundary and the rule for each.][Inside: owned and hidden. On the line: the contract, small and stable, the only way across. Outside: uses only the contract.]
  #q[What changes, and what stays the same, when a logical boundary becomes physical?][Same contract; crossing becomes a network call (latency, partial failure), and it gains independent deploy, scale and failure.]
]

= Granularity and the boundary test

Move 3 (*Size*): is each piece the right size? *Granularity* is how much responsibility sits in one component, on two separate dimensions. *Logical* granularity is how responsibility is divided (a monolith can have fine internal modules). *Deployment* granularity is how independently pieces build, deploy, scale and fail ("microservice" does not mean "tiny").

#tradeoff(
  [*Coarse* (fewer, larger): fewer things to deploy and monitor, fewer but larger interactions. Fits a small team, a stable domain, one release rhythm. *Smell:* a "god" component where unrelated jobs change together.],
  [*Fine* (many, small): independent releases and maximum flexibility, but constant interactions and high operational cost. Fits parts that change, scale or fail at different rates. *Smell:* a *distributed monolith*: nothing deploys or works alone.],
  left-label: "Coarse-grained",
  right-label: "Fine-grained",
)

*Forces to weigh:* single responsibility · high cohesion, low coupling · independent deployability · team boundaries (Conway's law) · different *change*, *scale* and *failure* rates. Your Step 2 characteristics are evidence: a scalability requirement on one part is a reason to give it its own boundary.

=== The boundary test (Validate, check 1)

#cards(
  ([1 · One job], [Name it in one sentence with no "and"?]),
  ([2 · Owns its data], [The *only* component that writes it?]),
  ([3 · Local change], [A typical change touches only this one?]),
  ([4 · Thin contract], [Others need only a few calls or events?]),
  color: c-req,
)

#case("Campus events: one EventService")[
  One `EventService` does everything. Listings change weekly; ticket sales spike hard when a popular event opens; door check-in happens on the night from phones on patchy Wi-Fi; organizers and attendees have different permissions; reads outnumber writes 100 : 1; the team is 4 developers.
]

#model(title: "A defensible sizing")[
  - *Keep* listings and organizer/attendee roles together in *Events*: roles are permissions on the same data. One policy module holds the checks.
  - *Split Ticketing* (seat inventory, orders): a different *scale* rate (the opening spike) and *failure* need (zero seats sold twice at 5,000 concurrent buyers).
  - *Split Check-in*: different *timing* (only on the night), and it must keep working on a poor network.
  - *Read model, not a new service*, for browsing, *only if* the 100 : 1 ratio actually hurts.
  - *Cost:* three contracts and an event to keep the door list current. With 4 developers, keep them *logical* until a characteristic forces one out.
]

Lab 5 later formalises Size as the 3-Question Test with KEEP / SPLIT / MERGE (guide 04). For L6, one line of *why* per split or keep is enough.

#selftest[
  #q[State the four boundary-test questions.][One job (no "and")? Owns its data (only writer)? Local change? Thin contract?]
  #q[A library's Catalog changes twice a year; Recommendations change weekly. What does that suggest?][Separate them: different change rates, so each recommendation release would risk the catalog.]
  #q[Name the smell at each end of the granularity spectrum.][Too coarse: a god component. Too fine: a distributed monolith.]
]

= Story ownership

The boundary test starts from each component. Check 2 starts from each *user story* ("As a \<role\>, I want \<action\> so that \<benefit\>") and asks which *one* component owns it.

#remember[
  *Owner:* holds the story's main rule and writes its data. *Exactly one* per story (one component may own many). \
  *Collaborators:* read from or notified by the story. Keep the list short: it is your *coupling map*. \
  *No owner* → a component is missing → *Find*. *Two owners* → a wall is in the wrong place → *Group*. *Long list* → too fine or grouped wrongly → *Size / Group*.
]

#table(
  columns: (1.1fr, 0.75fr, 1.2fr, 1.5fr),
  table.header[Bike-share story][Owner][Collaborators][Result],
  [Unlock a bike so I can ride.], [Fleet & Docks], [Membership (`checkPass()`), Trips (hears `BIKE_UNLOCKED`)], [✓ Pass],
  [Get a credit when a broken bike cut my trip short.], [none], [—], [✗ No owner → *Find*: add "grant a goodwill credit" to Billing.],
  [As crew, see which docks are empty.], [Fleet *and* Rebalancing], [—], [✗ Two owners → *Group*: both kept dock counts. Fleet writes; Rebalancing reads.],
  [Pause my pass while travelling.], [Membership], [Billing, Trips, Fleet, Maintenance, Notifications (5)], [✗ Long list → *Size / Group*: why would Maintenance care? Trim to one event.],
)

Failing a check is not failing: going back a move is *the process working*. The list is v1 only when both checks pass and you have recorded what you changed.

#selftest[
  #q[What makes a component the owner of a story rather than a collaborator?][It holds the main rule and writes the story's data; collaborators only provide reads or are notified.]
  #q[“Cancel my gym class booking” is claimed by both Booking and Billing. Diagnose and fix.][Two owners → Group. Booking owns the cancel rule and status; Billing reacts to `BOOKING_CANCELLED`.]
]

= Tactics, trade-offs and ADRs

#pipeline(4)

Characteristics *suggest* tactics; they never *dictate* a technology. Every tactic buys one characteristic and costs something, and the cost is part of the answer.

#table(
  columns: (auto, 1.3fr, 1.2fr),
  table.header[Characteristic][Candidate tactics][What they cost],
  [*Performance*], [Caching, indexing, load balancing, read models], [Stale data, invalidation, memory],
  [*Scalability*], [Stateless services, horizontal scale-out, queues], [State handling, eventual consistency],
  [*Availability*], [Redundancy, failover, several zones, health checks], [Infrastructure, cost, operations],
  [*Fault tolerance*], [Isolation, timeouts, fallbacks, async hand-offs], [More paths to test, delayed results],
  [*Security*], [Encryption, role-based access, audit logs, least privilege], [Key management, admin work, latency],
)

#remember[
  *ADR = Title · Status (Proposed / Accepted / Superseded) · Context · Decision · Consequences (+ and −)*, plus *Compliance* (how we verify it, against a measurable target) and *Notes* (when to revisit). *Name the rejected options:* one option is not a decision. *Name honest negatives:* they tell you what to watch and when to revisit.
]

#case("Island ferry: car-deck booking")[
  *Need:* "Drivers must know there is room for their car before they drive to the terminal." *Characteristics:* data accuracy (reliability), time to market. *Constraints:* live before summer (12 weeks), 2 developers, and the terminal's old ticket system sells walk-up spaces and has no live interface.
]

#adr(
  title: "ADR-003 · Reserve a fixed share of each car deck for online booking",
  status: "Accepted",
  ctx: [Drivers are turned away after a long drive. 12 weeks, 2 developers. The terminal system cannot be queried live. Drivers: data accuracy, time to market.],
  options: [*A* live link to the terminal system: accurate, but no interface exists; won't fit 12 weeks. *B* nightly copy of terminal capacity: quick, but stale by evening, so double-selling. *C* split the deck: online sells up to 60% of car spaces, the terminal the rest.],
  decision: [*C.* Each side is the only writer of its share, so nothing needs syncing and nothing is sold twice. Reject A: too slow. Reject B: stale data breaks the accuracy driver.],
  consequences: [*+* Live on time, nothing to integrate. *+* Zero double-sold spaces by design. *−* Online spaces can sail empty while walk-ups are turned away. *−* The 60% is a guess until we have data.],
  compliance: [Zero oversold sailings per month; p95 booking confirmation < 2 s at 300 concurrent users on the July long weekend.],
  notes: [Revisit if online spaces sit unused on more than 20% of sailings, or the terminal system is replaced.],
)

#tradeoff(
  [Accuracy without integration: one writer per share, so "is there room?" is always true. Fast to build.],
  [Utilisation: space can sit empty on one side while the other is full. The split becomes a rule we must tune.],
)

#selftest[
  #q[List the five core ADR sections and the two extras.][Title, Status, Context, Decision, Consequences; plus Compliance and Notes.]
  #q[Name one availability tactic and its cost.][Redundancy/failover; costs infrastructure, money and operations.]
  #q[What makes a Compliance line strong?][It is measurable and can fail (e.g. zero oversold sailings per month).]
]

= Iterating on feedback

#pipeline(5)

No first design survives real users, and that is expected. *Evolve, don't restart:* feed the evidence back through the pipeline and change only the requirement, boundary or tactic it touches, usually with a new ADR that *supersedes* the old one (which stays in the record as *Superseded*).

*Ferry, eight weeks after launch:* 30% of online car bookings are no-shows on weekday sailings, and walk-up drivers are turned away while online spaces sail empty. That is exactly the negative consequence ADR-003 predicted.

#table(
  columns: (auto, 1fr),
  table.header[Step][Walk the loop back],
  [*Gather*], [Missing evidence: no-shows by sailing and weekday; walk-up demand by sailing.],
  [*Translate*], [At risk: reliability of the "room for your car" promise and utilisation. New requirement: unused reserved spaces < 5% per sailing at departure.],
  [*Decompose*], [Missing responsibility: *release unclaimed online spaces*, with its own *timing* (45 minutes before departure). Its owner is whoever writes the online share (Reservations), which publishes `SPACES_RELEASED` so the terminal can sell them. No new component.],
  [*Decide*], [ADR-007 supersedes ADR-003: keep the split, release online spaces not checked in 45 minutes before departure. Cost: a late online driver can lose their space, so the rule is shown at booking.],
)


#selftest[
  #q[A gym's waitlist "never moves" because people don't cancel. Walk the loop: -ility, requirement, boundary question.][Reliability of capacity. Requirement: no-show seats < 5% per class. Decompose: "release unconfirmed seats" (own timing), owned by Booking, which publishes `SEAT_RELEASED`. Decide: a new ADR.]
]

#summary[
  #table(
    columns: (auto, 1fr),
    table.header[Idea][Remember],
    [Pipeline], [Gather → Translate → Decompose → Decide → Iterate (a loop). Decompose = Find → Group → Size → Validate.],
    [Ladder], [Need → requirement → characteristic → tactic → technology. Only the requirement is testable; technology goes in an ADR.],
    [Requirement], [*Metric + threshold + conditions*: "p95 booking < 1 s at 1,500 users, 5:45–6:15 a.m." Percentiles, not averages.],
    [Confusable pairs], [Performance/scalability · availability (up)/reliability (correct) · fault tolerance (survive)/resilience (recover) · security (lock)/privacy (policy) · modifiability (change)/deployability (ship).],
    [Implicit], [Unstated but likely. Hypothesise, then validate with evidence (logs, interviews, peaks).],
    [Three lenses], [Actor (people) · event (past-tense facts) · workflow (stages). Agreement = evidence. Business-verb names.],
    [Group], [By *data and change*, not actor. Roles are permissions. Split what changes, scales or fails differently.],
    [Why moves], [Data · Change · Lifecycle · Characteristic · Cost.],
    [Boundary], [Inside (owned, hidden) · contract (small, stable) · outside (uses the contract). Direct table reads = leak.],
    [Logical/physical], [Dashed module vs solid own process + DB. Same contract. Physical only when a characteristic demands it.],
    [Granularity], [Logical vs deployment. Too coarse = god component; too fine = distributed monolith.],
    [Boundary test], [One job · owns its data · local change · thin contract.],
    [Story ownership], [One owner. None → Find; two → Group; long list → Size/Group.],
    [ADR], [Title, Status, Context, Decision, Consequences + Compliance, Notes. Rejected options. Honest negatives.],
    [Iterate], [Evidence → superseding ADR. Change what the evidence touches; keep the rest.],
  )
]
