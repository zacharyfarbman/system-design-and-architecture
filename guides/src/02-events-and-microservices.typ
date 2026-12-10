#import "template.typ": *
#import "template.typ": tradeoff as tradeoff-base
#import "diagrams.typ": *

// a centred diagram with a short caption underneath, kept on one page
#let fig(d, c) = block(breakable: false, width: 100%, above: 12pt, below: 14pt)[
  #align(center, d)
  #v(-2pt)
  #align(center, text(font: sans, size: 8pt, fill: c-muted, c))
]

#show: guide.with(
  title: "Events & Microservices",
  subtitle: "Own your data, sagas, sync vs async, events vs commands, orchestration vs choreography, the event bus, subscription bugs, the gateway and partial failure (L4, Labs 2–4)",
  accent: c-evt,
  exam: "Q1",
  intro: callout("Why this guide matters for the final", c-key)[
    *Exam question 1 is a case like the event-driven and microservices labs.* You will be given a diagram (an event flow, a list of bus subscriptions, or a message flow) and asked a few short questions about it: what happens when a step fails, which subscription is wrong, what an arrow costs, what changes when a feature is added. Each answer is "a couple of sentences". The marks go to the answer that names the *mechanism* (who waits, who subscribes to what, who owns the data) and the *cost* of the design, not to the one that repeats the diagram.
  ],
)

#set table(inset: (x: 6pt, y: 4.5pt))
#show table: set text(size: 9.5pt)
#let tradeoff(..args, left-label: "What it buys", right-label: "What it costs") = block(breakable: false, width: 100%, above: 10pt, below: 10pt, tradeoff-base(..args, left-label: left-label, right-label: right-label))

= Microservice principles

Lecture 4 tells the story of distributed architecture as a lineage: each style fixed the pain of the one before it, and each fix created a new cost. Knowing the chain helps you explain *why* microservices have the rules they do.

#table(
  columns: (22%, 1fr, 1fr),
  table.header[Style][What it fixed][What it cost],
  [*Client-server*], [Everyone needs the same data and rules: keep them in one place, on a server.], [The server is a bottleneck and a single point of failure.],
  [*SOA*], [Each department rebuilt the same logic: share reusable services, wired by a smart central bus (the ESB).], [The smart bus and its shared database became a new monolith: every change went through one team.],
  [*Microservices*], [The central bottleneck: keep the services, make the pipes dumb, give each service its own data.], [Data is spread out, there is no transaction across services, and synchronous chains are fragile.],
  [*Event-driven*], [Waiting, cascading outages and rigid workflows: announce facts instead of calling.], [Eventual consistency, and the flow is harder to see and trace.],
)

== The two questions to ask of every design

#cards(
  ([Q1 · Does the sender wait?], [*Synchronous*: the sender waits for the reply (a phone call). *Asynchronous*: the sender hands off a message and moves on (a text message). Asked of *one arrow*.]),
  ([Q2 · Who decides what happens next?], [*Orchestration*: one coordinator owns the sequence (a conductor). *Choreography*: nobody is in charge, each part reacts to what just happened (dancers and music). Asked of *one workflow*.]),
  color: c-evt,
)

The two questions are independent. Knowing that a design is asynchronous tells you nothing about whether it is orchestrated. Section 7 shows all four combinations.

== The four principles

#cards(
  ([Bounded context], [One business capability per service, a self-contained vertical slice (UI rules, logic, data).]),
  ([Independently deployable], [Built, tested and released alone, so one small team ships without waiting for others.]),
  ([Smart endpoints, dumb pipes], [Logic lives in the services. The channel only carries messages. The opposite of SOA's smart bus.]),
  ([Own your data], [Each service has a private store that only it touches. No shared database.]),
  color: c-evt,
  cols: 2,
)

#tradeoff(
  [Independent scaling (scale only the busy service) · small, frequent releases · fault isolation (a bug stays in one service) · small units that are easy to test.],
  [Every hop adds latency and a failure point · no ACID across services · combining data needs extra machinery · many moving parts to deploy, monitor and trace.],
)

#case("A campus events app")[
  Listings, registration, room booking and reminders share one deployable and one database. Registration spikes for an hour at the start of term and slows every page. Splitting *Registration* out, with its own data, lets it scale for that hour alone. The cost: the listing page can no longer join registration counts in SQL; it must ask Registration or keep a copy (section 3).
]

#trap[
  "Microservices means many small services that talk asynchronously." No. Microservices is about *boundaries and data ownership*. Services may call each other synchronously (the L4 synchronous checkout is a microservice design). Async is a separate choice, made arrow by arrow.
]

= Own your data

*The rule:* a service's data is reached only through that service's API or events. No other service reads or writes its tables, not even "just a read-only query".

Why it matters:
- *Change stays local.* The owner can rename a column, split a table or switch database products without breaking anyone, because nobody else depends on the schema.
- *Independent deploys.* A shared schema means a shared release: every team must agree before anyone migrates.
- *One writer, one truth.* If two services can write the same row, nobody can enforce its rules, and nobody knows whose bug it is.

#fig(
  components(
    (("Membership", "member logic", 0, 0, false), ("Classes", "class logic", 4.6, 0, false), ("Billing", "billing logic", 9.2, 0, false), ("Gym database", "every table", 4.6, -2.4, true)),
    (("Membership", "Gym database", "SQL", "sync"), ("Classes", "Gym database", "SQL joins", "sync"), ("Billing", "Gym database", "SQL", "sync")),
  ),
  [Before: three "services" share one database. Any schema change touches all three, so they are not really independent.],
)

#fig(
  components(
    (("Membership", "members, plans", 0, 0, true), ("Classes", "classes, bookings", 4.6, 0, true), ("Billing", "invoices, charges", 9.2, 0, true)),
    (("Classes", "Membership", "isActive(id)", "sync"), ("Classes", "Billing", "CLASS_BOOKED", "async")),
  ),
  [After: each service owns its data (solid border = own process and store). Classes asks Membership through its API and announces bookings; Billing reacts.],
)

#compare(
  [Classes needs to check membership, so give it read access to the members table. Reads can't hurt anything.],
  [Classes asks Membership (`isActive(id)`) or keeps its own copy updated from Membership's events. A direct read couples Classes to Membership's schema: when Membership changes the table, Classes breaks, and the two can no longer deploy apart.],
)

#key[
  *Copies are allowed; ownership is not shared.* Another service may keep a copy of data it needs (for speed or availability), refreshed from the owner's events. The copy is read-only and may be slightly stale. The owner stays the single writer and the source of truth.
]

= Reading across services: API composition vs CQRS

If nobody shares a database, a screen that needs data from three services can't use a join. L4 gives two ways to combine data at the application level.

#case("A library: the \"My account\" page")[
  The page shows current *loans* (owned by Loans), *holds* (owned by Holds) and *fines* (owned by Fines). Three services, three stores, one screen.
]

#table(
  columns: (18%, 1fr, 1fr),
  table.header[][API composition (aggregator)][CQRS read model],
  [*How*], [An aggregator (often the API gateway) calls the Loans, Holds and Fines APIs and merges the answers into one response.], [Each service publishes an event when its data changes (`BOOK_BORROWED`, `HOLD_PLACED`, `FINE_CHARGED`). An Account View service subscribes and keeps its own pre-joined copy.],
  [*Freshness*], [Live: always the current values.], [Eventually consistent: may be a moment behind.],
  [*Read speed*], [Several calls per page; as slow as the slowest service.], [One fast read from a store shaped for this screen.],
  [*If a source is down*], [That part of the page fails (or shows a fallback).], [The page still loads, with the last known values.],
  [*Cost*], [Many calls per request; coupled in time to every source.], [An extra service and store; duplicated data; staleness.],
  [*Good fit*], [Low traffic, or the answer must be exact right now.], [High-traffic screens, dashboards, reports, search.],
)

*CQRS* (Command Query Responsibility Segregation) keeps the side that changes data apart from the side that reads it. Each service still writes its own data; the read side is a separate, ready-made copy.

#tip[
  To choose, ask *"what goes wrong if this number is two seconds old?"* A fines total on an account page: nothing much, so a read model is fine. The number of seats left before a concert purchase: oversold seats, so read it live from the owner (composition), or have the owner enforce it at purchase time.
]

#selftest[
  #q[Name the four microservice principles from L4.][Bounded context (one business capability), independently deployable, smart endpoints and dumb pipes, own your data.]
  #q[A teammate gives Shipping read-only access to the Orders table "to save an API call". Give two reasons this breaks own-your-data.][Shipping is now coupled to the Orders schema, so Orders can't change its tables without breaking Shipping; and the two can no longer be deployed independently (any migration needs both teams). Shipping should call the Orders API or keep its own copy from Orders' events.]
  #q[A gym dashboard shows today's class bookings, revenue and new members, from three services. API composition or CQRS? Justify with one cost.][CQRS read model: a dashboard is read often and can be a few seconds stale, so a pre-joined copy built from events gives fast reads and survives a source outage. Cost: an extra service and store, duplicated data, eventual consistency.]
]

= Losing ACID: sagas and compensation

Inside one database, a transaction gives you *ACID* for free: *Atomicity* (all or nothing: one step fails, every step rolls back), *Consistency* (only valid states are saved), *Isolation* (concurrent transactions don't see each other's half-done work) and *Durability* (once committed, it survives a crash).

Across services there is no shared transaction. Each service commits to its own store. If the third of three steps fails, the first two are *already committed* and nothing undoes them automatically.

== The saga pattern

A *saga* is a sequence of local transactions, one per service. If a step fails, the saga runs a *compensating action* for every step that already succeeded, *in reverse order*.

#case("A ferry crossing booking")[
  Booking is the orchestrator. Step 1: Seats holds a seat. Step 2: Payment charges the card. Step 3: Boarding issues the boarding pass. Boarding's printer service is down, so step 3 fails.
]

#fig(
  msgflow(step: 0.58,
    ("Booking", "Seats", "Payment", "Boarding"),
    (
      ("Booking", "Seats", "HoldSeat", "sync"),
      ("Seats", "Booking", "seat held", "reply"),
      ("Booking", "Payment", "ChargeCard", "sync"),
      ("Payment", "Booking", "charged", "reply"),
      ("Booking", "Boarding", "IssuePass", "sync"),
      ("Boarding", "Booking", "failed", "fail"),
      ("Booking", "Payment", "RefundCard", "fail"),
      ("Booking", "Seats", "ReleaseSeat", "fail"),
    ),
  ),
  [A saga with compensation. Step 3 fails, so the orchestrator undoes step 2, then step 1: reverse order. Red = failure path.],
)

#remember[
  *Compensate in reverse order, only the steps that succeeded.* Failure at step 3: refund the card, then release the seat. Failure at step 2: release the seat (nothing to refund). Failure at step 1: nothing to undo; just tell the customer.
]

#key[
  *A compensation is a new business action, not a rollback.* The refund is a real, visible event: the customer may see the charge and then the refund on their statement, and may get two emails. Design for that (clear messages, refund timelines). Some steps can't be undone at all (an SMS already sent can only be followed by an apology), so put irreversible steps as late in the saga as you can.
]

== Who runs the compensation?

- *Orchestrated saga:* the coordinator knows the sequence, so it knows what to undo. Easy to see and test.
- *Choreographed saga:* there is no coordinator. Each service that did something must *subscribe to the failure event* and undo its own work. If Payment publishes `PAYMENT_DECLINED`, Seats must listen for it and release the seat. If nobody subscribes, the seat stays held forever (a subscription bug, section 10).

#compare(
  [Wrap the three calls in one database transaction so it rolls back automatically.],
  [There is no shared database: each service owns its store, so there is no transaction that spans them. Reaching into their databases to make one would break own-your-data. Use a saga: local commits plus compensating actions.],
)

#selftest[
  #q[Why can't a microservice workflow simply roll back when the last step fails?][Each service committed to its own database; there is no shared transaction across services, so the earlier commits stand. They must be undone by new compensating actions.]
  #q[A grocery saga: reserve items → take payment → book a delivery slot. Slot booking fails. List the compensations in order.][Refund the payment, then release the reserved items (reverse order of the steps that succeeded).]
  #q[Same saga, but payment fails. What compensations run?][Only release the reserved items. Payment never succeeded, and the slot was never booked.]
  #q[In a choreographed saga, who releases the reserved items when payment is declined?][The service that reserved them (Inventory or Picking), because it subscribes to the payment-declined event and runs its own compensation. No coordinator exists to do it.]
]

= Sync vs async

#table(
  columns: (20%, 1fr, 1fr),
  table.header[][Synchronous (request-response)][Asynchronous (message or event)],
  [*Sender*], [Waits for the reply before it continues.], [Hands the message to a broker or queue and moves on.],
  [*Answer*], [Immediate success or failure.], [No final answer yet: status is PENDING until the work finishes.],
  [*Coupling*], [In time: the callee must be up and fast *right now*.], [Only to the broker and the message format.],
  [*If the receiver is down*], [The call fails, and so does everything waiting on it.], [The message waits in a durable queue: late, not lost.],
  [*Cost*], [Latency adds up; availability multiplies down.], [Eventual consistency; harder to trace; needs durable queues and retries.],
)

#fig(
  msgflow(step: 0.58,
    ("Rider app", "Booking", "Seats", "Payment", "Boarding"),
    (
      ("Rider app", "Booking", "BookCrossing", "sync"),
      ("Booking", "Seats", "HoldSeat", "sync"),
      ("Seats", "Booking", "120 ms", "reply"),
      ("Booking", "Payment", "ChargeCard", "sync"),
      ("Payment", "Booking", "250 ms", "reply"),
      ("Booking", "Boarding", "IssuePass", "sync"),
      ("Boarding", "Booking", "180 ms", "reply"),
      ("Booking", "Rider app", "confirmed", "reply"),
    ),
  ),
  [A synchronous chain: the rider waits for every hop, one after another.],
)

== The arithmetic of a sync chain

#remember[
  *Latency adds. Availability multiplies.*
  - Latency of a sequential chain = the *sum* of every hop (plus network overhead): 120 + 250 + 180 = *550 ms* before the rider sees anything.
  - Availability of the whole call = the *product* of every service it needs: A#sub[chain] = A#sub[1] × A#sub[2] × … × A#sub[n].
]

#case("Worked example: the ferry chain")[
  Booking, Seats, Payment and Boarding are each up *99%* of the time. A booking needs all four, so:
  #align(center)[0.99 × 0.99 × 0.99 × 0.99 = 0.99#super[4] ≈ *0.961*, about *96.1%*.]
  That is roughly *3.9% downtime*: over a 30-day month (720 hours) about *28 hours* when booking fails, versus about 7 hours for a single 99% service. Each service is "pretty reliable"; the chain is not. Adding a fifth 99% service drops it to 0.99#super[5] ≈ 95.1%.
]

#tip[
  In an exam answer, show the multiplication. "Availability is coupled" earns part marks; "three services at 99% each gives 0.99#super[3] ≈ 97% for the whole call, worse than any single service" earns full marks because it names the mechanism *and* the number.
]

== The same booking, asynchronous

#fig(
  msgflow(step: 0.58,
    ("Rider app", "Booking", "Broker", "Seats", "Payment"),
    (
      ("Rider app", "Booking", "BookCrossing", "sync"),
      ("Booking", "Rider app", "PENDING", "reply"),
      ("Booking", "Broker", "TRIP_REQUESTED", "async"),
      ("Broker", "Seats", "TRIP_REQUESTED", "async"),
      ("Seats", "Broker", "SEAT_HELD", "async"),
      ("Broker", "Payment", "SEAT_HELD", "async"),
      ("Payment", "Broker", "PAYMENT_TAKEN", "async"),
    ),
  ),
  [Booking saves the request, answers PENDING at once and publishes. Each service reacts in its own time.],
)

The rider sees PENDING at once and CONFIRMED a moment later: *eventual consistency*. If Boarding is down for ten minutes, bookings are still taken and paid; passes go out when it recovers. Booking now depends only on the broker.

#key[
  *Two kinds of decoupling (Lab 3).* *Reference decoupling*: no service holds a reference to another, only to the bus (Lab 3 measured zero cross-service references). *Temporal decoupling*: the publisher doesn't wait for the subscribers, or even need them to be running. Temporal decoupling is the more important one, because it is what changes how the system fails and how it grows.
]

#trap[
  "Async is always better." Use a synchronous call when the caller *cannot continue without the answer*: a parking app must know the card was authorised before it lifts the gate. Async is right when the caller only needs to know the work will happen (send the receipt, award points, update the dashboard).
]

#selftest[
  #q[In one sentence each, define a synchronous and an asynchronous interaction.][Synchronous: the sender waits for the reply before continuing. Asynchronous: the sender hands the message to a broker or queue and moves on without waiting.]
  #q[A checkout calls Stock (99.5%), Payment (99%) and Shipping (99.5%) synchronously. What is the availability of the checkout call, roughly? Show the working.][0.995 × 0.99 × 0.995 ≈ 0.980, about 98%. The chain is less available than any single service, because it needs all three at once.]
  #q[The same three hops take 100 ms, 300 ms and 200 ms. How long does the customer wait, and why?][About 600 ms plus network overhead: the calls run one after another and each waits, so latencies add.]
  #q[The checkout becomes event-driven and the email service is down for an hour. What happens to orders and to emails?][Orders are still taken, paid and shipped, because nobody waits for the email service. The emails wait in the durable queue and are sent when it recovers: late, not lost.]
]

= Event vs command

#table(
  columns: (20%, 1fr, 1fr),
  table.header[][Event][Command],
  [*Means*], [A fact: something already happened.], [A request: please do something.],
  [*Grammar*], [Past tense. `SEAT_HELD`, `PAYMENT_DECLINED`, `TicketsIssued`.], [Imperative. `HoldSeat`, `ChargeCard`, `IssueTickets`.],
  [*Receivers*], [Zero, one or many subscribers. The publisher doesn't know who.], [Exactly one intended handler. The sender knows who.],
  [*Can it be refused?*], [No: it already happened. Subscribers decide how to react.], [Yes: the receiver may reject or fail it.],
  [*Couples the sender to*], [Nothing but the event format.], [The receiver and its ability to do the job.],
)

#compare(
  [`SEND_EMAIL` published to the bus, and `CHARGE_CARD` as an event name.],
  [`BOOKING_CONFIRMED` is the event; the email service *decides* to send an email when it hears it. `ChargeCard` is a command to Payment; Payment answers with the event `PAYMENT_TAKEN` or `PAYMENT_DECLINED`.],
  wrong-label: "✗ Confused naming",
  right-label: "✓ Clean naming",
)

#key[
  *An event's meaning is part of the contract.* `RIDE_REQUESTED` means "someone asked". `DEPOSIT_HELD` means "the money is secured". Two events can arrive one millisecond apart and mean completely different things. A subscriber that picks the wrong one does the wrong business action, and no retry or monitoring will catch it (section 10).
]

#tip[
  Quick test for an arrow: *does the sender need a specific receiver to do it?* Command (usually from an orchestrator). *Is the sender announcing what it did?* Event (from the service that owns the fact).
]

= Orchestration vs choreography

Both coordinate a multi-step workflow. They differ in *who decides the next step*.

#case("Concert ticket checkout")[
  Three steps: hold the seats, take payment, issue the tickets. Below, the same workflow wired two ways.
]

#fig(
  msgflow(step: 0.58,
    ("Checkout", "Seats", "Payment", "Tickets"),
    (
      ("Checkout", "Seats", "HoldSeats", "async"),
      ("Seats", "Checkout", "SEATS_HELD", "async"),
      ("Checkout", "Payment", "TakePayment", "async"),
      ("Payment", "Checkout", "PAYMENT_TAKEN", "async"),
      ("Checkout", "Tickets", "IssueTickets", "async"),
      ("Tickets", "Checkout", "TICKETS_ISSUED", "async"),
    ),
  ),
  [Orchestration: Checkout sends commands and hears back events. The whole sequence is written in one place.],
)

#fig(
  msgflow(step: 0.58,
    ("Checkout", "Broker", "Seats", "Payment", "Tickets"),
    (
      ("Checkout", "Broker", "CART_SUBMITTED", "async"),
      ("Broker", "Seats", "CART_SUBMITTED", "async"),
      ("Seats", "Broker", "SEATS_HELD", "async"),
      ("Broker", "Payment", "SEATS_HELD", "async"),
      ("Payment", "Broker", "PAYMENT_TAKEN", "async"),
      ("Broker", "Tickets", "PAYMENT_TAKEN", "async"),
    ),
  ),
  [Choreography: nobody calls anybody. The sequence emerges from who subscribes to what.],
)

#compare(
  [*One coordinator owns the sequence.* The workflow is visible and testable in one place, and so is compensation. Cost: the coordinator must know every step and every participant; adding a step means editing it; it is a point of coupling (and a bottleneck if it grows).],
  [*Each service reacts to events.* Loose coupling: add a reaction without touching anyone, no central bottleneck. Cost: the workflow is implicit, spread across subscriptions, so it's hard to see, test and debug; each service must handle its own compensation.],
  wrong-label: "Orchestration",
  right-label: "Choreography",
)

#table(
  columns: (24%, 1fr, 1fr),
  table.header[Situation][Orchestration][Choreography],
  [*Add a side reaction* (award points after payment)], [Edit the coordinator to call Rewards.], [Rewards subscribes to `PAYMENT_TAKEN`. Nothing else changes.],
  [*Add a gating step* (fraud check before tickets)], [Edit the coordinator: one place.], [Re-wire subscriptions: Fraud listens to `PAYMENT_TAKEN`, Tickets must now listen to `FRAUD_CLEARED`. Two services change.],
  [*"Order 4471 is stuck"*], [Ask the coordinator: it knows the step.], [Trace events across services. Needs a correlation ID on every event plus tracing.],
  [*Compensation*], [The coordinator runs it.], [Each service subscribes to failure events.],
)

== The four combinations

Q1 (wait?) and Q2 (who decides?) are independent, so there are four wirings.

#table(
  columns: (10%, 1fr, 1fr),
  table.header[][Orchestration][Choreography],
  [*Sync*], [A coordinator calls each service and waits (the L4 synchronous checkout). Not event-driven.], [Each service calls the next one directly and waits (the Lab 3 direct-call chain). Fragile: every link is a hard dependency.],
  [*Async*], [*Mediator topology*: a coordinator sends commands through the broker and never blocks (section 8).], [*Broker topology*: services react to events on the broker.],
)

#trap[
  "Orchestration means synchronous." No. An orchestrator can drop a command on a queue, save "waiting for payment", and move on. That is *asynchronous orchestration*. Answer Q1 and Q2 separately for every design.
]

= Broker vs mediator topology

Event-driven architecture does not mean "no coordinator". L4 names two topologies. In *both*, every message travels asynchronously through a broker. They differ only in Q2.

#table(
  columns: (20%, 1fr, 1fr),
  table.header[][Broker topology][Mediator topology],
  [*Who decides the next step*], [Nobody. Each service reacts to events (choreography).], [A mediator: it sends commands and tracks each workflow's state (orchestration).],
  [*Messages*], [Events only.], [Commands on per-service queues, reply events on an event channel.],
  [*Strength*], [Add reactions freely; no central bottleneck.], [The whole workflow is visible and changeable in one place.],
  [*Weakness*], [The flow is implicit and hard to debug end to end.], [The mediator must know every step: more coupling to it.],
  [*Tools*], [A broker alone (event log or message queue).], [A workflow engine on top of a broker.],
)

== Inside a mediator

The mediator keeps a small record per workflow instance. When a reply event arrives, it looks up that record to decide what to send next.

#table(
  columns: (auto, 1fr, auto),
  table.header[Step][What arrives / what the mediator sends][State saved (order 4471)],
  [1], [`CART_SUBMITTED` arrives. A saga record is created.], [`STARTED`],
  [2], [Sends `HoldSeats` to the Seats queue, then moves on.], [`WAITING_FOR_SEATS`],
  [3], [`SEATS_HELD` arrives → sends `TakePayment`.], [`WAITING_FOR_PAYMENT`],
  [4], [`PAYMENT_TAKEN` arrives → sends `IssueTickets`.], [`WAITING_FOR_TICKETS`],
  [4′], [If `PAYMENT_DECLINED` arrives instead → sends `ReleaseSeats` (compensation).], [`CANCELLED`],
)

#key[
  *The mediator decides; the broker carries.* A broker on its own only gives you choreography. Orchestration needs something that keeps state and issues commands. And the mediator is not the synchronous orchestrator of L4's checkout: it never blocks on a call.
]

#tip[
  "Which topology?" Tie it to the workflow. Many independent side reactions, frequent new consumers: broker. A critical, money-moving, multi-step workflow where support must answer "where is order 4471?": mediator. One system can use both, chosen per workflow.
]

#selftest[
  #q[Classify each as an event or a command: `ReserveBay`, `BAY_RESERVED`, `PAYMENT_DECLINED`, `NotifyDriver`.][Command, event, event, command. Events are past-tense facts; commands are imperative requests to one handler.]
  #q[Why is `SEND_RECEIPT` a poor event name? Give a better design.][It is a command dressed as an event: it tells someone what to do. Publish the fact, e.g. `PURCHASE_COMPLETED`, and let the receipt service decide to send a receipt.]
  #q[Marketing wants points awarded for every paid ticket order. What changes under choreography, and under orchestration?][Choreography: only the new Rewards service, which subscribes to the payment event; no existing service changes (if the payload has what it needs). Orchestration: the coordinator must be edited to send the new command.]
  #q[True or false: an event-driven system cannot be orchestrated. Explain.][False. In the mediator topology a mediator sends commands through the broker and tracks state; every message is still asynchronous. That is asynchronous orchestration.]
]

= The event bus: subscriptions and ordering

A Q1 case usually gives you a *subscription table*. Read it as: when this event appears, these services run, and each may publish more events.

*Case: a grocery delivery service.*

#table(
  columns: (15%, 29%, 1fr, 29%),
  table.header[Service][Listens for][Does][Publishes],
  [Ordering], [(customer taps Buy)], [Saves the basket as PENDING], [`BASKET_PLACED`],
  [Payment], [`BASKET_PLACED`], [Charges the card], [`PAYMENT_TAKEN` or `PAYMENT_DECLINED`],
  [Picking], [`PAYMENT_TAKEN`], [Picks the items in store], [`BASKET_PICKED`],
  [Alerts], [`PAYMENT_TAKEN` and `PAYMENT_DECLINED`], [Texts the customer], [(nothing)],
  [Delivery], [`BASKET_PICKED`], [Assigns a driver], [`DRIVER_ASSIGNED`],
)

== How a FIFO bus delivers

Lab 3's bus, and the one in the trainer, follows three rules:
+ Publishing *appends* the event to the back of a queue. The publisher carries on.
+ The bus takes the *oldest* event and delivers it to each subscriber, in subscription order.
+ A subscriber may publish new events while handling one. They join the back of the queue, so one event can cascade into many.

To trace a case: write the queue on paper, pop the front event, list who hears it, append what they publish, repeat. An event with no subscribers is published and simply goes nowhere.

#fig(
  busflow(step: 0.62, (
    ("Ordering", "BASKET_PLACED", ("Payment",)),
    ("Payment", "PAYMENT_TAKEN", ("Picking", "Alerts", "Rewards")),
    ("Picking", "BASKET_PICKED", ("Delivery",)),
    ("Rewards", "POINTS_AWARDED", ()),
    ("Delivery", "DRIVER_ASSIGNED", ()),
  )),
  [The happy path after adding a Rewards subscriber. `POINTS_AWARDED` was queued before `DRIVER_ASSIGNED` because Rewards handled `PAYMENT_TAKEN` before Delivery heard `BASKET_PICKED`.],
)

== Adding a subscriber

Rewards was added by one subscription in Rewards' own code: listen for `PAYMENT_TAKEN`. Payment publishes to the bus, not to a named receiver, so it doesn't know or care how many listeners there are. *No existing service changed* (Lab 3 measured zero modified services, against three files for the direct-call version).

#key[
  *Adding a subscriber never changes the publisher.* The limits: (1) the event must already carry the fields the new service needs, otherwise the publisher's payload must change; (2) a new step that must *gate* the flow (a fraud check before picking) is not a side reaction: it must be inserted into the chain, which changes what the next service subscribes to.
]

== Ordering and duplicates

One queue keeps its order, but a real distributed system has no single global order, and a broker that guarantees delivery usually means *at least once*: the same event can arrive twice. So consumers must be *idempotent* (handling an event twice has the same effect as once) and should check current state before acting (section 12).

#selftest[
  #q[In the grocery table, list every event published on a declined payment, in order.][`BASKET_PLACED`, then `PAYMENT_DECLINED`. Alerts texts the customer but publishes nothing; Picking never runs because it listens only to `PAYMENT_TAKEN`.]
  #q[A Favourites service will remember what each customer buys. It needs the item list, but `PAYMENT_TAKEN` carries only the basket ID and amount. What must change?][Either Payment adds the item list to the `PAYMENT_TAKEN` payload (the publisher changes, because the payload is contract), or Favourites subscribes to `BASKET_PLACED`, which carries the items, and keeps only the ones later paid. Adding the subscriber is free only if the payload already has what it needs.]
  #q[Why should an event consumer be idempotent?][Brokers usually deliver at least once, and retries resend messages, so the same event can arrive twice. An idempotent consumer gives the same result either way (no double points, no double charge).]
]

= Subscription bugs

Lab 3's central lesson: *the bus can work perfectly and the system can still be wrong.* If a service subscribes to an event whose meaning doesn't match its business rule, it does the wrong thing, reliably.

#case("A bike-share dock")[
  Rental publishes `RIDE_REQUESTED` when a rider taps Unlock. Payment holds a deposit and publishes `DEPOSIT_HELD` or `DEPOSIT_REFUSED`. Dock unlocks the bike and publishes `BIKE_UNLOCKED`; Trips starts the trip clock. Alerts tells the rider about a refused deposit.

  *The bug:* Dock subscribes to `RIDE_REQUESTED`. A rider with an expired card taps Unlock.
]

#fig(
  busflow(step: 0.62, (
    ("Rental", "RIDE_REQUESTED", ("Payment", "Dock")),
    ("Payment", "DEPOSIT_REFUSED", ("Alerts",), "fail"),
    ("Dock", "BIKE_UNLOCKED", ("Trips",)),
    ("Alerts", "RIDER_NOTIFIED", ()),
    ("Trips", "TRIP_STARTED", ()),
  )),
  [Before the fix, deposit refused: Dock reacted to the *request*, so the bike unlocks and a trip starts with no deposit.],
)

The infrastructure did its job. Dock heard the event it asked for. The fault is that `RIDE_REQUESTED` means "someone asked", and Dock's rule is "only unlock a secured ride".

*The fix is a subscription change, not new logic:* Dock listens for `DEPOSIT_HELD`, the event that means the money is actually secured.

#fig(
  busflow(step: 0.62, (
    ("Rental", "RIDE_REQUESTED", ("Payment",)),
    ("Payment", "DEPOSIT_REFUSED", ("Alerts",), "fail"),
    ("Alerts", "RIDER_NOTIFIED", ()),
  )),
  [After the fix, deposit refused: `DEPOSIT_HELD` never appears, so Dock never runs. No other service changed.],
)

On the happy path the chain becomes `RIDE_REQUESTED` → `DEPOSIT_HELD` (to Dock) → `BIKE_UNLOCKED` → `TRIP_STARTED`: the bike unlocks only once the deposit is held.

#tradeoff(
  [Unpaid rides are impossible: the rule "unlock only secured rides" is now enforced purely by which event Dock hears. Rental, Payment and Alerts didn't change.],
  [The bike now unlocks only after the deposit clears: the rider stands at the dock a few seconds longer, longer if the payment provider is slow. During that gap the bike is not marked as taken, so a second rider at a kiosk could request the same bike. A guaranteed-wrong outcome became a sometimes-wrong one: a better trade, still a trade.],
  left-label: "What the fix buys",
  right-label: "What it costs",
)

If the gap matters, close it: Dock *reserves* the bike on `RIDE_REQUESTED`, unlocks it on `DEPOSIT_HELD`, and *releases* the reservation on `DEPOSIT_REFUSED`. That is one more subscription and more state for Dock to manage.

== A catalogue of subscription bugs

#table(
  columns: (24%, 1fr, 1fr),
  table.header[Bug][Symptom][Fix],
  [*Acts on the request, not the outcome*], [Work happens even when an earlier step failed (bike unlocked, stock used, seat issued).], [Subscribe to the success event of the step it depends on.],
  [*Nobody listens to the failure event*], [Something reserved is never released (a seat held forever after `PAYMENT_DECLINED`).], [The service that reserved it subscribes to the failure event and compensates.],
  [*Wrong success event*], [Right action at the wrong time ("Your groceries are on the way" texted on `PAYMENT_TAKEN`, before picking).], [Subscribe to the event that means the fact the message claims (`DRIVER_ASSIGNED`).],
  [*Two services react to the same job*], [Duplicate work (two receipts, double points).], [One owner per reaction; the other unsubscribes.],
  [*A loop*], [A reacts to B's event and publishes something B reacts to, forever.], [Break the cycle: one of them should react only to a distinct, final event.],
  [*An expected subscriber is missing*], [An event is published with "no subscribers" and a step silently never happens.], [Add the missing subscription; alert on events nobody consumed.],
)

#remember[
  *The subscription test:* for every subscriber, ask *"has the thing my action depends on actually happened yet?"* If the event only says someone *asked*, the subscription is wrong for any action that costs money, stock or trust.
]

#model(title: "Model Q1 answer: \"What is wrong with Dock's subscription, and what does the fix cost?\"")[
  Dock subscribes to `RIDE_REQUESTED`, which only records that a rider asked. Payment and Dock both hear it, so Dock unlocks the bike without knowing Payment refused the deposit: an unpaid ride. Dock should subscribe to `DEPOSIT_HELD`, which is published only when the deposit is secured; no other service changes. The cost is a timing gap: the bike unlocks a few seconds later, and until then it isn't marked as taken, so two riders could request it at once.
]

#selftest[
  #q[A pet daycare: Booking publishes `STAY_REQUESTED`; Payment publishes `DEPOSIT_PAID` or `DEPOSIT_FAILED`; Kennels assigns a kennel on `STAY_REQUESTED`. What goes wrong, and what is the one-line fix?][When the deposit fails, a kennel is still assigned for a stay nobody paid for, because Kennels reacts to the request. Fix: Kennels subscribes to `DEPOSIT_PAID`.]
  #q[After that fix, name the trade-off.][Kennels are assigned later, after payment clears. During the gap the kennel isn't held, so two paid bookings for the last kennel can both succeed: overbooking under concurrency.]
  #q[Seats holds seats on `CART_SUBMITTED`, but nothing in the system listens for `PAYMENT_DECLINED`. What is the bug and its symptom?][Missing compensation subscription: when payment is declined, nobody releases the held seats, so they stay unavailable to other buyers. Seats should subscribe to `PAYMENT_DECLINED` and release them.]
  #q[Why won't retries, logging or monitoring catch a subscription bug like the bike-share one?][Nothing fails technically: the bus delivers every event and every handler succeeds. The error is in the meaning of the chosen event, a design decision, so it only shows up as a wrong business outcome.]
]

= The gateway as an enforced boundary

An *API gateway* is the single front door to a set of services. It checks the caller's identity, applies rate limits, routes each request to the right service, and can compose responses (section 3). Lab 4's lesson is sharper: *a boundary that is documented but not enforced is not a boundary.*

#case("A city parking app")[
  The driver's app buys parking permits. Requests should go app → gateway (verify token, rate limit) → Permits. A developer finds the Permits service's internal address and calls it directly with a forged token.
]

#fig(
  components(
    (("Driver app", "nothing (UI)", 0, 0, true), ("Gateway", "routes, limits", 4.4, 0, true), ("Auth", "tokens, keys", 4.4, 2.4, true), ("Permits", "permits, rates", 8.8, -2.4, true)),
    (("Driver app", "Gateway", "request + token", "sync"), ("Gateway", "Auth", "verify(token)", "sync"), ("Gateway", "Permits", "forward", "sync"), ("Driver app", "Permits", "bypass: no check", "fail")),
  ),
  [The intended path goes through the gateway, which applies the token check. The red bypass skips it: the rule still exists in Auth, but nothing on that path applies it.],
)

In Lab 4 the same fake token was sent twice. Through the gateway: every request blocked, the balance untouched. Around the gateway: every request succeeded and money moved. The validation code was identical both times. *Only the path changed.* That is the difference between a *policy* (a rule written down) and a *control* (something that applies the rule on every path).

== Two kinds of boundary failure

#table(
  columns: (16%, 1fr, 1fr),
  table.header[][Security-boundary failure][Service-boundary failure],
  [*What broke*], [Identity was not checked, or a forged caller got through.], [A service that owns needed data or work is down.],
  [*Evidence*], [Operations succeed that should have been blocked; gateway blocks = 0 with an invalid token.], [Operations fail with a valid token; gateway blocks = 0, "service unavailable" errors.],
  [*Parking example*], [Forged token buys a permit by calling Permits directly.], [Rates service is down, so both "show price" and "buy permit" fail, because Permits needs Rates for every purchase.],
)

#tradeoff(
  [One enforced place to check identity and limits, so no business service has to trust its caller blindly. Cross-cutting rules (auth, throttling, logging) live once, not in every service.],
  [An extra hop on every request (latency) · the gateway needs its own scaling and monitoring · it is a single point of failure unless replicated · it can turn into a bottleneck if business logic creeps into it.],
)

#key[
  *Make the bypass impossible, not just discouraged.* Put services on a private network that only the gateway can reach, and have services verify the token too (do not trust a call just because it arrived). Keep business logic out of the gateway: it routes and guards, the services decide (smart endpoints, dumb pipes).
]

#trap[
  "We have a rule that apps must use the gateway" is not an answer to a security question. Ask: *is there any path to the service that does not pass the check?* If yes, the rule is only a policy.
]

= Partial failure: timeout, retry, circuit breaker

In a distributed system some parts fail while others keep working. The system neither fully succeeds nor fully fails: it does both. This is the normal state, not an exception.

#case("A silent partial failure")[
  A parking payment is flagged as suspicious by a Fraud service, which tries to tell the driver through Alerts. Alerts is down. Fraud catches the error and reports "check complete". The payment went through, the flag was raised, and nobody was told. Every success counter looks healthy. *"The alert was raised" and "the driver was told" are now two separate facts*, and only one happened (Lab 4, Experiment 4). Count lost side effects explicitly, and queue the alert so it is sent late rather than lost.
]

== The resilience patterns (Lab 2)

Lab 2's claim: *the network is not reliable, not fast and not free, and every pattern that hides one of those facts charges you somewhere else.*

#table(
  columns: (17%, 1fr, 1fr),
  table.header[Pattern][What it buys][What it costs],
  [*Timeout*], [Caps how long a caller waits for a slow dependency: predictable latency, threads freed.], [A call that would have succeeded slowly becomes a definite failure. Set it below the dependency's normal latency and you throw away good work.],
  [*Retry*], [Recovers from brief, random losses: more requests succeed.], [More load on a dependency that may already be struggling (a *retry storm* if many clients retry at once); more waiting; *duplicates* if the first attempt actually worked.],
  [*Circuit breaker*], [After repeated failures it stops calling the dependency for a while: the failing service gets room to recover, callers get a fast answer.], [Blocked calls are still failures for the user. It protects the *dependency*, not the caller.],
  [*Fallback*], [Something useful instead of an error: a cached price, "we'll text you", a queued request.], [Stale or reduced answers; more paths to build and test.],
)

#remember[
  *Each pattern creates the problem the next one solves.* Loss motivates retry; retry's load motivates timeouts; timeouts' waste motivates the breaker; the breaker's blocked calls need a fallback. No pattern is free. In an answer, name *which bill* the charge moved to: load, latency, failed requests, or staleness.
]

== The circuit breaker's states

#flow(color: c-evt)[CLOSED][OPEN][HALF-OPEN][CLOSED]

*CLOSED:* calls pass through and failures are counted. When failures reach the threshold the breaker goes *OPEN:* calls are refused at once, without touching the network. After a reset timeout it goes *HALF-OPEN* and lets one trial call through. If the trial succeeds it closes again; if it fails, it goes back to OPEN.

Retries and a breaker interact: each failed attempt counts toward the breaker's threshold, so retries can trip it after a single bad request. If requests arrive back to back while the breaker is open, and blocked calls take no time, the breaker may stay open longer than the outage itself (Lab 2's overloaded profile finished *faster*, with *one* success in eight: the faster number was the worse outcome).

== Retries need idempotency

A timeout does not tell you the request failed. It tells you *you stopped waiting*. The dependency may have done the work and lost only the reply. Retry it, and the work happens twice.

#case("A double charge")[
  The parking app sends `ChargeCard` for 12.50 with a 2-second timeout. Payment charges the card, but its reply is slow, so the app times out and retries. Without protection the driver is charged 25.00.
]

An operation is *idempotent* if doing it twice has the same effect as doing it once. Reads are naturally idempotent; "set permit status to ACTIVE" is too; "charge 12.50" and "add 10 points" are not, unless you make them so:

```txt
Client: generate one idempotency key per logical action
        ChargeCard(key = "permit-88213", amount = 12.50)    -> timeout
        ChargeCard(key = "permit-88213", amount = 12.50)    -> retry, SAME key

Payment: on each request
        if key already in processed_keys: return the saved result   (no new charge)
        else: charge, save (key -> result), return result
```

The same idea protects event consumers: store the IDs of events already handled, and skip a repeat. Rewards keyed by order ID awards points once, however many times `PAYMENT_TAKEN` arrives.

#remember[
  *Only retry what is safe to repeat.* Retry with a limit on attempts, with growing waits between them (backoff, plus a little randomness so clients don't retry in step), and only for idempotent operations or requests that carry an idempotency key.
]

#tip[
  For a Q1 failure scenario, walk the same three questions: *What does the user see?* (error, PENDING, a fallback) · *What state is left behind?* (held seat, charge, lost alert, and who compensates) · *What protects the rest of the system?* (timeout, breaker, durable queue, idempotency).
]

#selftest[
  #q[What is the difference between a policy and a control, using the gateway bypass?][A policy is a written rule ("validate every token"); a control applies it on every path. When callers can bypass the gateway, the validation rule still exists but nothing applies it, so a forged token succeeds.]
  #q[Accounts is down and a request with a valid token fails. Security-boundary or service-boundary failure? What evidence would you point at?][Service-boundary failure: the token was valid and the gateway blocked nothing (blocks = 0), yet operations failed with "service unavailable" because the service that owns the data was missing.]
  #q[A circuit breaker opens after three failures. Whom does it protect, and who still pays?][It protects the failing dependency (and the threads waiting on it) from more load. The users still pay: their blocked requests fail, just faster.]
  #q[A booking call times out and the client retries. Why can this double-book, and what prevents it?][The first request may have succeeded with only the reply lost, so the retry books again. Send an idempotency key with each logical action; the service returns the saved result for a key it has already processed instead of booking twice.]
]

#summary[
  #table(
    columns: (auto, 1fr),
    table.header[Idea][One-line version],
    [*Two questions*], [Does the sender wait? (sync/async, per arrow) · Who decides what happens next? (orchestration/choreography, per workflow). Independent.],
    [*Four principles*], [Bounded context · independently deployable · smart endpoints, dumb pipes · own your data.],
    [*Own your data*], [Only the owner reads or writes its store. Others use its API or events; copies are read-only and may be stale.],
    [*Reading across*], [API composition: live, many calls, fails with any source. CQRS read model: fast, survives outages, eventually consistent.],
    [*No ACID across services*], [Saga = local commits + compensating actions in reverse order. A compensation is a new, visible business action.],
    [*Sync chain arithmetic*], [Latency adds (100 + 300 + 200 = 600 ms). Availability multiplies (0.99#super[3] ≈ 97%).],
    [*Async*], [Publish and move on; PENDING then CONFIRMED (eventual consistency); late, not lost. Temporal decoupling beats reference decoupling.],
    [*Event vs command*], [Event: past-tense fact, many subscribers, can't be refused (`SEAT_HELD`). Command: imperative, one handler, can fail (`HoldSeat`).],
    [*Orchestration*], [Visible workflow, easy compensation; coordinator knows every step (coupling, edits for every change).],
    [*Choreography*], [Loose, add reactions freely; flow implicit, hard to debug; each service compensates for itself.],
    [*Topologies*], [Broker = async choreography. Mediator = async orchestration (commands through the broker, saved state, never blocks).],
    [*Event bus*], [FIFO: publish appends, oldest delivered to each subscriber in order, handlers may publish more. Adding a subscriber never changes the publisher (if the payload suffices).],
    [*Subscription bugs*], [Subscribe to the outcome, not the request. Someone must subscribe to every failure event that needs compensation. The fix opens a timing gap: name it.],
    [*Gateway*], [Single enforced front door. A rule with a bypass is a policy, not a control. Costs a hop and a possible single point of failure.],
    [*Partial failure*], [Some parts fail while others run. Timeout, retry, breaker, fallback: each moves the cost to another bill. Retry only idempotent operations (idempotency keys).],
  )

  #remember[
    *Every Q1 answer:* name the mechanism (who waits, who subscribes to what, who owns the data) + the consequence (what the user sees, what state is left) + the cost of the design or fix.
  ]
]
