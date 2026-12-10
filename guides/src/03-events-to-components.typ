#import "template.typ": *
#import "diagrams.typ": *

// ---------------------------------------------------------------------
// Running example: an invented coastal ferry operator. Riders book a
// vehicle spot on a sailing. Components from the L6 v1 list:
//   Booking · Manifest (deck space per sailing) · Payment · Notify · Schedule
// ---------------------------------------------------------------------

// the ferry booking lifecycle; v1 = before reconciling with the flow (section 8)
#let booking-sm(v2: false) = statemachine(
  (("Held", 0, 0), ("Confirmed", 4.4, 0), ("CheckedIn", 8.8, 0), ("Boarded", 13.2, 0),
   ("Released", 0, -1.8), ("Cancelled", 4.4, -1.8), ("NoShow", 8.8, -1.8)),
  (("Held", "Confirmed", [FarePaid \ \[hold live\]], "ok"),
   ("Confirmed", "CheckedIn", [RiderCheckedIn \ \[≤2h\]], "ok"),
   ("CheckedIn", "Boarded", "VehicleBoarded", "ok"),
   ("Held", "Released", "FareDeclined | HoldExpired", "fail"),
   ("Confirmed", "Cancelled", if v2 { [RiderCancelled \[≥24h\] \ SailingCancelled] } else { "RiderCancelled [≥24h]" }, "fail"),
   ("CheckedIn", "NoShow", "SailingDeparted [not boarded]", "fail")),
  initial: "Held", final: ("Boarded", "Released", "Cancelled", "NoShow"),
)

#show: guide.with(
  title: "Events to Components",
  subtitle: "Message flows, state machines, the consistency boundary and the component contract (L7)",
  accent: c-beh,
  exam: "Q1 · Q2 · Q3",
  intro: callout("What the exam asks for", c-key)[
    *Q1* gives you a flow diagram and asks what it implies: who waits for whom, what breaks when a service fails, which arrow is wrong. *Q2/Q3* ask you to componentize and say *why*. L7's "why" is behavioural: _these states and rules share one lifecycle and must change together, so they live in one component._ One invented case (a ferry's vehicle booking system) runs through every section.
  ],
)

= Two views of behaviour

L6 left you with a *v1 component list* and a pile of events from the event lens. A pile is flat: it does not say who sends each event, who receives it, in what order, or what the event *does* to the component that receives it. L7 looks at the *same events* from two sides.

#case("The ferry booking system (used in every section)")[
  An island ferry sells vehicle spots on each sailing. A rider reserves a crossing in the app. A deck spot is *held for 15 minutes* while the fare is charged. Once paid, the rider gets an e-ticket. Check-in opens *2 hours* before sailing; the car is scanned on the ramp when it boards. Things go wrong: the card is declined, the hold runs out, the rider cancels, the weather cancels the sailing, the rider never shows.

  *v1 components (from L6):* Booking · Manifest (deck space and lanes per sailing) · Payment · Notify · Schedule.
]

```txt
FARE_PAID   BOOKING_CONFIRMED   HOLD_EXPIRED   RIDER_CHECKED_IN   VEHICLE_BOARDED
SAILING_CANCELLED   FARE_DECLINED   SAILING_DEPARTED
-> the event lens gives a set: no order, no sender, no receiver, no effect
```

#cards(
  ([View 1 · Between components], [*"What does it exchange?"* A *message-flow (sequence) diagram*: participants, time order, direction, sync vs async. Gives the component's *Reads* and *Writes*, and shows its coupling.]),
  ([View 2 · Within a component], [*"What does it own?"* A *state machine*: states, the events that move it, guards, failure paths. Gives its *States, Rules, Failures* and *consistency boundary*.]),
  color: c-beh,
)

Take `FARE_PAID`. In the flow it is a dashed arrow from Payment to Booking: Payment does not wait. Inside Booking it is the trigger `FarePaid` that moves a booking from *Held* to *Confirmed*, but only if the 15-minute hold is still live.

#key[
  *Same events, two questions.* The flow is a component's outside (its traffic); the state machine is its inside (its rules). Stack them and you get a *component contract* and a *boundary you can defend*. Where the views disagree, one of them has a gap.
]

L7 sits between *Decompose* and *Decide* in the L6 pipeline: it does not invent components, it *tests* the v1 list with behaviour. The lecture did this with a café; the exam will use a new domain, so practise the *method*.

#align(center, pipeline(3))

#selftest[
  #q[What does a message-flow diagram add to the event lens's pile of events?][Participants (who sends, who receives), time order (top to bottom), direction, and the kind of each arrow (sync call or async message).]
  #q[Which contract rows come from the flow view, and which from the state view?][Flow: Reads (incoming arrows), Writes (outgoing arrows). State machine: States, Rules (transitions, guards, forbidden moves), Failures (failure transitions), consistency boundary (what one transition changes all-or-nothing).]
  #q[Why can the two views be "reconciled"?][They describe the same events: the event on an arrow into a component is the event that triggers a transition inside it, so each view checks the other.]
]

= Message-flow diagrams

A message-flow diagram is the UML sequence diagram, read as "events flowing between components". *Participants* are boxes with dashed lifelines. Each *arrow* is one message, and *top to bottom is time*. Commands are imperatives (`ChargeFare`); events are past-tense facts (`FARE_PAID`). *Solid* = synchronous call, the sender waits. *Dashed* = asynchronous, the sender drops it on a queue and moves on. *Dotted* = the reply to a sync call.

#flow[1 · Participants (v1 list + actor)][2 · Events in time order][3 · Sender and receiver of each][4 · Sync or async, with a reason][5 · Failures as their own diagram]

The happy path for "reserve a crossing":

#align(center, msgflow(
  ("Rider App", "Booking", "Manifest", "Payment", "Notify"),
  (("Rider App", "Booking", "ReserveCrossing", "sync"),
   ("Booking", "Manifest", "HoldDeckSpace", "sync"),
   ("Manifest", "Booking", "held: lane 4", "reply"),
   ("Booking", "Rider App", "held, 15 min", "reply"),
   ("Booking", "Payment", "ChargeFare", "async"),
   ("Payment", "Booking", "FARE_PAID", "async"),
   ("Booking", "Manifest", "BOOKING_CONFIRMED", "async"),
   ("Booking", "Notify", "BOOKING_CONFIRMED", "async")),
  gap: 2.8,
))

#table(
  columns: (auto, auto, 1fr),
  table.header[Arrow][Kind][Why this kind],
  [App → Booking `ReserveCrossing`], [sync], [The rider is looking at the screen and needs "you have a spot" or "sold out".],
  [Booking → Manifest `HoldDeckSpace`], [*sync*], [Booking cannot say "held" until it *knows* a spot exists. Selling the last spot twice is the failure to prevent. *The one arrow that must wait.*],
  [Booking → Payment `ChargeFare`], [async], [The hold gives Payment 15 minutes. No spinner while the card network answers.],
  [Payment → Booking `FARE_PAID`], [async], [A fact Booking reacts to when it arrives.],
  [Booking → Manifest, Notify `BOOKING_CONFIRMED`], [async], [Nobody needs to wait for the e-ticket or the manifest update.],
)

#trap[
  The two `BOOKING_CONFIRMED` arrows are *one published event delivered to two subscribers*, not two messages Booking chose to send. Booking does not know who listens; adding a Loyalty subscriber changes nothing in Booking.
]

== The failure flow is a separate diagram

One diagram per scenario. The declined card starts the same way (first four arrows unchanged), then:

#align(center, msgflow(
  ("Rider App", "Booking", "Manifest", "Payment", "Notify"),
  (("Booking", "Payment", "ChargeFare", "async"),
   ("Payment", "Booking", "FARE_DECLINED", "fail"),
   ("Booking", "Manifest", "BOOKING_RELEASED", "async"),
   ("Booking", "Notify", "BOOKING_RELEASED", "async")),
  gap: 2.8, legend: false,
))

Notify has no "if payment failed" branch: it subscribes to `BOOKING_RELEASED` and tells the rider. Manifest frees the spot for the same reason. *Fault tolerance is expressed by which events exist and who subscribes*, as in the declined-payment run in Lab 3.

#tip[
  "The customer must not wait for X" is your cue for a dashed arrow. "X must be confirmed before anything else happens" is your cue for a solid one. Quote the scenario's words in your justification.
]

#selftest[
  #q[In the ferry happy path, which arrow must be synchronous, and why?][`HoldDeckSpace` (Booking → Manifest). Booking cannot promise a spot until Manifest confirms one exists; otherwise the last spot can be sold twice.]
  #q[Why draw the declined card as its own diagram?][One diagram per scenario keeps time order readable. The failure is a different set of events, and subscribers react to those events with no if-statements.]
  #q[Sketch the flow for "a rider cancels 3 days before sailing" (Rider App, Booking, Payment, Manifest, Notify). Mark sync or async.][
    #align(center, msgflow(
      ("Rider App", "Booking", "Payment", "Manifest", "Notify"),
      (("Rider App", "Booking", "CancelBooking", "sync"),
       ("Booking", "Rider App", "cancelled", "reply"),
       ("Booking", "Payment", "BOOKING_CANCELLED", "async"),
       ("Booking", "Manifest", "BOOKING_CANCELLED", "async"),
       ("Payment", "Notify", "REFUND_ISSUED", "async")),
      gap: 2.5, legend: false,
    ))
    `CancelBooking` is sync: the rider must learn whether it was accepted (the 24-hour rule can refuse it). Refund and freed spot are async: nobody waits for them.
  ]
]

= What the arrows imply: coupling

#remember[
  Ask two questions of every arrow. *1. Does the sender need the answer before it can continue?* If yes: sync (or a hold-and-compensate design). *2. What happens to the sender if the receiver is slow or down?* Sync: so is the sender. Async: the message waits on the queue and the sender carries on.
]

#table(
  columns: (auto, 1fr, 1fr),
  table.header[][Synchronous (solid)][Asynchronous (dashed)],
  [Buys], [Immediate answer; simple to reason about and trace.], [Sender keeps going; services scale alone; the queue absorbs spikes and outages.],
  [Costs], [Caller blocked; one slow service stalls the chain; availability multiplies down.], [Eventual consistency; harder to trace end to end.],
  [Surfaces], [Responsiveness, consistency; availability *coupling*.], [Scalability, fault tolerance, elasticity.],
  [Implies], [Timeout, idempotent retry, circuit breaker (L4).], [A broker with durable queues and a retry / dead-letter policy.],
)

The last two rows are the L6 ladder: *arrow type → characteristic → tactic → technology*.

== Worked example: the all-sync first draft

A first draft often calls everything directly. Each solid arrow returns a reply (not drawn); the rider waits for all of them.

#align(center, msgflow(
  ("Rider App", "Booking", "Manifest", "Payment", "Notify", "Loyalty"),
  (("Rider App", "Booking", "ReserveCrossing", "sync"),
   ("Booking", "Manifest", "HoldDeckSpace", "sync"),
   ("Booking", "Payment", "ChargeFare", "sync"),
   ("Booking", "Notify", "SendETicket", "sync"),
   ("Booking", "Loyalty", "AddPoints", "sync"),
   ("Booking", "Rider App", "confirmed", "reply")),
  gap: 2.6, legend: false,
))

*Read the coupling off the picture.* Booking has four outgoing solid arrows: four runtime dependencies. If each service is up 99.5% of the time, a reservation needs all five up: $0.995^5 approx 0.975$, about *97.5%*, or roughly 18 hours a month when nobody can book. Much of that comes from *Notify and Loyalty*, which the rider does not need in order to hold a ticket. Latency adds up the same way.

#compare(
  [_"Make everything async, async is better."_ Then `HoldDeckSpace` is fire-and-forget and two riders can both be told they hold the last spot.],
  [Keep `HoldDeckSpace` sync (Booking cannot continue without the answer). Make the e-ticket and points reactions to `BOOKING_CONFIRMED`, so a slow SMS gateway never blocks a booking. Cost: the e-ticket may arrive seconds later.],
)

== Reading coupling from any diagram

+ *Count solid arrows out of each participant.* Each is a runtime dependency; the most is your tight-coupling point.
+ *Follow sync chains.* If A calls B and B calls C, A depends on C. Long chains multiply failure and latency.
+ *Dependency is not the arrowhead.* For a call, the caller depends on the callee. For an event, the *subscriber* depends on the publisher's event; the publisher depends on nobody.
+ *Commands couple more than events.* An async command (`ChargeFare`) still names its receiver; an event (`BOOKING_CONFIRMED`) does not know who reacts, so fan-out is cheap.

Making `ChargeFare` sync instead is also defensible: the rider sees "paid" in one step. The cost is that Booking's availability now includes the card network's, and you need a timeout plus an idempotent retry for "charged but the reply was lost". The marks are in naming what each choice *buys and costs*.

#trap[
  "Async means no coupling." Async removes *temporal* coupling (both up at once), not all coupling: subscribers still depend on the event's name and fields, and the workflow still needs every step eventually.
]

#selftest[
  #q[State the two questions you ask of every arrow.][(1) Does the sender need the answer before it can continue? (2) What happens to the sender if the receiver is slow or down?]
  #q[Booking makes four sync calls, each to a service up 99% of the time. Roughly what availability can that request have, and what is the lesson?][$0.99^4 approx 0.96$, about 96% (less with Booking's own uptime). Availability multiplies down along sync chains, so every non-essential sync call costs availability.]
  #q[For the event arrow `FARE_PAID` (Payment → Booking), which side depends on which?][Booking (subscriber) depends on Payment's event name and fields. Payment depends on nobody; it publishes even if no one listens.]
  #q[Turning `SendETicket` into a reaction to `BOOKING_CONFIRMED` serves which characteristic, at what cost?][Availability / fault tolerance (a down SMS gateway no longer blocks bookings) and responsiveness. Cost: eventual consistency (the ticket lags) and harder tracing.]
]

= State machines: states, transitions, guards

The flow shows `FARE_PAID` arriving at Booking. It does *not* say whether Booking may confirm. What if the hold already ran out, or the booking is already confirmed? Those answers live *inside* Booking, in its lifecycle.

#table(
  columns: (auto, 1fr, 1fr),
  table.header[Piece][What it is][What you build from it],
  [*State*], [A condition the component *rests in* until the next event.], [A persisted status field.],
  [*Transition*], [A move between states, triggered by an event.], [A business rule: one code path.],
  [*Guard*], [A condition in brackets on a transition: `[hold live]`.], [A check before the move; if false, no move.],
  [*Initial / final*], [Where it starts (●→) / no way out (double border).], [Creation logic / read-only records.],
  [*Undrawn move*], [Any pair of states with no arrow.], [A request the component must *reject*.],
)

The Booking lifecycle (v1). The top row is the happy path; the red arrows are section 5.

#align(center, booking-sm())

Read each happy-path transition as a rule sentence. This is how a diagram turns into marks:

- *When* `FarePaid` arrives *and* the booking is Held *and* the hold has not expired, *then* set Confirmed.
- *When* the rider checks in *and* the booking is Confirmed *and* sailing is 2 hours away or less, *then* set CheckedIn.
- *When* the ramp scanner reports the car *and* the booking is CheckedIn, *then* set Boarded (final).

*Where they come from:* status words in the business's language ("held", "confirmed") are states. Time and limit words ("within 15 minutes", "2 hours before") are guards or timers. `HoldExpired` is raised by *Booking's own clock*, not by another component; note that, because section 8 looks for an arrow behind every trigger.

#tip[
  Aim for *3 to 7 states*. Fewer than 3: maybe no real lifecycle. More than 7: often two lifecycles tangled together, which is a hint about the boundary (section 6).
]

#trap[
  Naming states as actions ("Charge card"). A state is a *condition you wait in* (Held, Confirmed). The action belongs on the transition or in the message it publishes.
]

#selftest[
  #q[What does each become in the built system: state, transition, guard?][State: a persisted status field. Transition: a business rule (code path) triggered by an event. Guard: a condition checked before the move; if false, the state does not change.]
  #q[Write `Confirmed → CheckedIn` on `RiderCheckedIn [≤2h]` as a rule sentence.][When the rider checks in and the booking is Confirmed and sailing is 2 hours away or less, set CheckedIn; otherwise refuse the check-in.]
  #q[A Booking lifecycle has 12 states, including Paid, Seated, MealOrdered and CabinAssigned. What does that suggest?][Several lifecycles tangled together (booking, meal order, cabin). Each may deserve its own state machine, and its own component if they share no rules or atomic data.]
]

= Forbidden moves and failure paths

Red arrows are *failure paths*. Each answers a "what if…?" and each is fault-tolerance work you must build.

#table(
  columns: (1fr, 1.1fr, 1.6fr),
  table.header[What if…][Transition][What Booking does],
  [card declined, or the 15 minutes run out], [Held → Released], [Publish `BOOKING_RELEASED`: Manifest frees the spot, Notify tells the rider.],
  [the rider cancels], [Confirmed → Cancelled, only `[≥24h]` before sailing], [Refuse inside 24 hours; otherwise mark Cancelled and start the refund.],
  [the rider never boards], [CheckedIn → NoShow on `SailingDeparted`], [Mark NoShow. No refund.],
)

== Every arrow you did not draw is a rule

Seven states give 42 possible ordered moves; the diagram draws six. The other 36 are *forbidden moves*, each a rule to enforce. Four that matter:

- *Held → CheckedIn:* no check-in without a paid ticket.
- *Released → Confirmed:* a payment after the hold expired cannot revive the booking; the spot may be sold.
- *Boarded → Cancelled:* no cancelling (and refunding) a crossing already taken.
- *Cancelled → Confirmed:* a cancelled booking does not come back; book again.

#key[
  *Undrawn = forbidden = validation logic.* When you present a state machine on the exam, name at least one forbidden move and say what the component does about it.
]

*What "reject" means.* A forbidden move never changes the state. Then it depends on how the request came in:
- *Sync request* (check-in tapped too early): return a clear refusal. Nothing else changes.
- *Async event that cannot be undone* (a late `FARE_PAID` for a Released booking): money moved, so reject *and* publish `LATE_FARE_REJECTED` so Payment refunds. That is a *compensating action*.
- *Duplicate* (`FARE_PAID` delivered twice, as at-least-once queues do): a no-op. Idempotent, not an error.

#trap[
  Drawing only the happy path. A lifecycle with no red arrows loses the fault-tolerance marks. Draw at least one failure path and say which state it ends in.
]

== Exercise: allowed or forbidden?

Use the Booking diagram in section 4. Decide *allowed* or *forbidden*, and say what Booking does.

#selftest[
  #q[A Confirmed booking receives `RiderCancelled` five days before sailing.][*Allowed.* The arrow is drawn and `[≥24h]` holds: Cancelled, refund starts.]
  #q[A Confirmed booking receives `RiderCancelled` six hours before sailing.][*Forbidden by the guard.* The arrow exists but `[≥24h]` is false: stays Confirmed, rider told cancellations close 24 h before.]
  #q[A Released booking (hold expired 3 minutes ago) receives `FarePaid`.][*Forbidden* (not drawn; Released is final). Stays Released; publish `LATE_FARE_REJECTED` so Payment refunds (compensation).]
  #q[A Held booking receives `RiderCheckedIn`.][*Forbidden* (Held → CheckedIn not drawn). Refuse: the fare is not paid.]
  #q[A Boarded booking receives `RiderCancelled`.][*Forbidden.* Boarded is final; the crossing was used.]
]

== Exercise: model a lifecycle from a conversation

#case("The sold-out waitlist")[
  _Terminal manager:_ When a sailing is full, a rider can join the *waitlist*; they are *Waiting*. When a spot frees up, the first person gets an *offer* and has 30 minutes to pay. If they pay, the entry is *done* (it becomes a booking). If the 30 minutes pass, they go back to Waiting, but only twice: after the third missed offer they are *dropped*. They can *leave* any time before they accept.
]

#selftest[
  #q[Draw the waitlist entry's state machine: every state, trigger, guard and failure path.][
    One strong answer (the dashed curve is a return edge):
    #align(center, statemachine(
      (("Waiting", 0, 0), ("Offered", 4.4, 0), ("Accepted", 8.8, 0),
       ("Withdrawn", 0, -1.8), ("Dropped", 4.4, -1.8)),
      (("Waiting", "Offered", "SpaceFreed", "ok"),
       ("Offered", "Accepted", [FarePaid \ \[≤30 min\]], "ok"),
       ("Offered", "Waiting", "OfferLapsed [misses < 3]", "back"),
       ("Offered", "Dropped", "OfferLapsed [3rd miss]", "fail"),
       ("Waiting", "Withdrawn", "RiderLeft", "fail")),
      initial: "Waiting", final: ("Accepted", "Withdrawn", "Dropped"),
    ))
    A rider who leaves while holding an offer needs `Offered → Withdrawn` too: a good catch if you drew it.
  ]
  #q[Name one forbidden move in your diagram and the rule it enforces.][E.g. *Waiting → Accepted*: nobody pays for a spot never offered (no queue jumping). Or *Dropped → Offered*: dropped riders get no more offers.]
  #q[Which transition must be atomic, and what changes with it?][`Offered → Accepted`: the state, the payment reference and cancelling the offer timer, together. Otherwise a paid rider could be dropped when the timer fires.]
]

= The consistency boundary

The *consistency boundary* is the data that *must succeed or fail together* when one transition happens. When a booking moves Held → Confirmed, Booking writes the *status*, the *payment reference* and the *ticket code*. If only some land, either the rider paid and has no ticket, or the expiry timer releases a *paid* booking and resells the spot. So all three go in *one local transaction*.

Inside one component that is easy: one database, one transaction. *Across components it is not*: no ACID across services (L4), only sagas with compensation and eventual consistency. That makes the boundary a *sizing tool*.

#remember[
  *What must change together stays together.* One lifecycle whose all-or-nothing writes are all local = a right-sized component.
]

#table(
  columns: (1fr, 1fr),
  table.header[What you see][What it suggests],
  [A transition needs an all-or-nothing write to data *another* component owns.], [The boundary cuts a consistency group: *merge*, or redesign as hold + compensation and *accept* eventual consistency.],
  [One component holds two lifecycles that never share a rule or a transaction.], [A *split* signal (check it against the other signals, as in Lab 5).],
  [One lifecycle; every atomic write is local.], [*Right-sized.* Keep it.],
)

One component may hold *several related lifecycles* (the lecture says so explicitly). Booking also keeps each booking's passenger list, editable until check-in and then locked. It shares rules with the booking, so it stays inside.

== Worked sizing decision: who owns deck space?

The hard case is the *last car spot*. Holding a spot (Manifest's data) and creating a Held booking (Booking's data) feel like one atomic step.

#align(center, components(
  (("Booking", "bookings, status, ticket codes", 0, 0, true),
   ("Manifest", "deck capacity, lanes", 4.4, 0, true),
   ("Payment", "charges, refunds", 8.8, 0, true)),
  (("Booking", "Manifest", "HoldDeckSpace", "sync"),
   ("Payment", "Booking", "FARE_PAID", "async")),
))

#tradeoff(
  [*Option B (drawn): Manifest owns capacity.* Booking asks for a hold with an expiry. Deck layout changes with *Operations*, booking rules with *Sales*: separate change drivers stay separate. Terminal walk-up sales can use Manifest directly.],
  [Hold and booking are not one transaction: you need the expiry and `BOOKING_RELEASED` to clean up, and for seconds they can disagree. One more sync dependency: Manifest down means nobody books.],
)

*Option A* (Booking owns the capacity counters) makes "hold and create" one local transaction, so overselling is impossible by construction. But Booking now changes whenever the vessel layout changes. Either is defensible if you *name the cost*.

#model(title: "Model answer · Q2/Q3 style")[
  *Component:* Manifest. · *Owns:* deck capacity and lane assignments per sailing. · *Why separate:* different data and change driver (vessel layout, Operations) from Booking (fares and cancellation policy, Sales); Booking only needs a yes/no hold, a thin sync contract. The hold has an expiry, so each component's all-or-nothing writes stay local. · *Cost:* a sync dependency on the reservation path, and eventual consistency between a released booking and a freed spot, handled by `BOOKING_RELEASED`.
]

#selftest[
  #q[Define the consistency boundary in one sentence.][The data that must succeed or fail together when one transition happens; it should fit in one component's local transaction.]
  #q[Why does it help you size a component?][No all-or-nothing updates across components. If a transition needs atomic changes in two components, merge them or redesign with compensation; one lifecycle with only local atomic writes is right-sized.]
  #q[A pet daycare has Kennel (kennel status) and Stay (stay status). Check-in must mark the kennel Occupied and the stay Active together, or a kennel is double-booked. Options?][Merge them (one lifecycle, one transaction), or keep them apart with a hold + expiry and a compensating release event, accepting brief inconsistency. Name the cost of your pick.]
]

= The component contract

Stack the two views and you have a buildable spec for one component. Every row comes from something you drew: *Reads* and *Writes* from the flow's incoming and outgoing arrows; *States* (3 to 7) from the state machine; *Rules* from its transitions, guards and undrawn moves; *Failures* from the red transitions and compensations; the *consistency boundary* from the all-or-nothing transitions.

Here is the finished contract for Booking. Items marked † were *missing* from the first drafts and were found by reconciling the views (section 8).

#contract(
  name: "Booking (ferry)",
  reads: [
    *Sync from Rider App:* `ReserveCrossing`, `CancelBooking` †, `CheckInRider`. \
    *Async:* `FARE_PAID`, `FARE_DECLINED` (Payment) · `VEHICLE_BOARDED` † (Manifest's ramp scanner) · `SAILING_DEPARTED` †, `SAILING_CANCELLED` (Schedule). \
    *Timer:* `HoldExpired`, Booking's own 15-minute clock (no arrow).
  ],
  writes: [
    *Sync:* `HoldDeckSpace` → Manifest (before a booking exists). *Async command:* `ChargeFare` → Payment (on entering Held). \
    *Events:* `BOOKING_CONFIRMED`, `BOOKING_RELEASED`, `BOOKING_CANCELLED` †, `RIDER_CHECKED_IN` †, `LATE_FARE_REJECTED`.
  ],
  states: [Held · Confirmed · CheckedIn · Boarded · Released · Cancelled · NoShow (7). Final: Boarded, Released, Cancelled, NoShow.],
  rules: [
    + Held → Confirmed only on `FarePaid` while the hold is live.
    + Check-in only from Confirmed, within 2 hours of sailing.
    + Rider cancels only from Confirmed, at least 24 h before sailing; a sailing cancellation cancels a Confirmed booking any time †.
    + No check-in or boarding without payment (Held → CheckedIn, Held → Boarded forbidden).
    + Final states never change: no un-cancelling, no refund after boarding.
  ],
  failures: [
    + Card declined or hold timer fires → Released; publish `BOOKING_RELEASED`.
    + `FARE_PAID` for a Released booking → reject; publish `LATE_FARE_REJECTED` (Payment refunds).
    + Sailing cancelled → Cancelled; publish `BOOKING_CANCELLED` (refund, spot freed) †.
    + Not boarded at departure → NoShow; no refund.
    + Manifest silent on `HoldDeckSpace` for 2 s → time out, create no booking, ask the rider to retry.
  ],
  boundary: [
    *Held → Confirmed:* status, payment reference and ticket code in one local transaction. *→ Cancelled:* status, reason and refund amount together. Deck space is *outside*: kept consistent with Manifest by the hold expiry and `BOOKING_RELEASED` / `BOOKING_CANCELLED` (eventual).
  ],
)

#compare(
  [*Rules:* "Booking makes sure bookings are valid." *Failures:* "Errors are handled." *Boundary:* "The database."],
  [*Rules:* name the transition, the guard and a forbidden move. *Failures:* name the trigger, the end state and the event or compensation. *Boundary:* name the transition and the fields that change together.],
)

#selftest[
  #q[Name the six contract rows and where each comes from.][Reads, Writes (flow: incoming / outgoing arrows); States, Rules (state machine: states; transitions, guards, undrawn moves); Failures (red transitions, compensations); Consistency boundary (the all-or-nothing transition).]
  #q[Why is "Boundary: the database" weak?][It names a technology, not the rule. Name the transition and the data that must change together, and say what is kept consistent outside it and how.]
  #q[`HoldExpired` is listed under Reads but no arrow delivers it. Mistake?][No: a timer raised by Booking's own clock. Saying so stops a reviewer hunting for a missing sender.]
]

= Reconciling the two views

The two views describe the same events, so each checks the other. In the lecture's third exercise one person draws the flow, one the state machine, and a third compares them. Anything in one view missing from the other is a *gap to fix*.

#remember[
  *The reconciliation rule.* Every arrow that changes the receiver's state must match a *drawn transition* with the same event. Every trigger needs an *arrow* (or a named timer). Every outgoing arrow must be *fired by a transition*. Every transition another component cares about must be *announced*.
]

== Worked example: Booking's first drafts

One teammate drew all of Booking's traffic (below). Another drew the v1 lifecycle in section 4.

#align(center, msgflow(
  ("Rider App", "Booking", "Payment", "Manifest", "Schedule"),
  (("Rider App", "Booking", "1 ReserveCrossing", "sync"),
   ("Booking", "Manifest", "2 HoldDeckSpace", "sync"),
   ("Booking", "Payment", "3 ChargeFare", "async"),
   ("Payment", "Booking", "4 FARE_PAID", "async"),
   ("Payment", "Booking", "5 FARE_DECLINED", "fail"),
   ("Booking", "Manifest", "6 BOOKING_CONFIRMED", "async"),
   ("Booking", "Manifest", "7 BOOKING_RELEASED", "async"),
   ("Rider App", "Booking", "8 CheckInRider", "sync"),
   ("Schedule", "Booking", "9 SAILING_CANCELLED", "async")),
  gap: 2.8,
))

#table(
  columns: (0.75fr, 1.6fr, 1.25fr),
  table.header[Pass][Check][Result],
  [*A* · Arrow → transition], [Each incoming arrow: which transition? 1 creates Held · 4 Held → Confirmed · 5 Held → Released · 8 Confirmed → CheckedIn · *9 → nothing*], [*Gap:* an event the lifecycle ignores. Add `SailingCancelled`: Confirmed → Cancelled.],
  [*B* · Trigger → arrow], [Each trigger: which arrow delivers it? `HoldExpired` is a timer (fine). *`RiderCancelled`, `VehicleBoarded`, `SailingDeparted`: no arrow.*], [*Gaps:* add `CancelBooking` (Rider App, sync), `VEHICLE_BOARDED` (Manifest), `SAILING_DEPARTED` (Schedule).],
  [*C* · Write → transition], [Each outgoing arrow: what fires it? 2 before creation · 3 entering Held · 6 Held → Confirmed · 7 Held → Released], [All matched.],
  [*D* · Transition → announced?], [Does anyone else need to know? *→ Cancelled:* Payment (refund), Manifest (free spot). *→ CheckedIn:* Manifest (loading order). → NoShow, → Boarded: nobody new.], [*Gaps:* publish `BOOKING_CANCELLED` and `RIDER_CHECKED_IN`. NoShow fires nothing, and that is fine.],
)

Also check *names*: `FARE_PAID` on the arrow and `FarePaid` on the transition are the same event. If one teammate wrote `PAYMENT_OK`, pick one name for both views. The reconciled lifecycle (v2) adds the missing trigger; the contract in section 7 already carries every fix (†).

#align(center, booking-sm(v2: true))

#trap[
  *Subscribing to the request instead of the outcome* (the Lab 3 bug in new clothes). If Notify sent e-tickets on a "crossing requested" event, unpaid riders would get tickets. Pass C catches it: the e-ticket must be fired by Held → Confirmed (`BOOKING_CONFIRMED`), not by creation.
]

#tip[
  On a Q1 diagram, run passes A and D first. "Published but nothing changes state" and "state changes but nobody is told" are the most common planted bugs. Name the fix: add a transition, add a subscriber, or subscribe to the success event.
]

== Exercise: reconcile the Manifest

Manifest tracks deck space for one sailing. Its traffic: *Reads* `HoldDeckSpace` (sync, Booking), `BOOKING_RELEASED` and `BOOKING_CANCELLED` (Booking), `SAILING_DEPARTED` (Schedule). *Writes* `DECK_NEARLY_FULL` (to Pricing) and `DECK_FULL` (to Booking and the app, to stop selling). Its lifecycle draft:

#align(center, statemachine(
  (("Open", 0, 0), ("NearlyFull", 4.4, 0), ("Full", 8.8, 0), ("Closed", 8.8, -1.8)),
  (("Open", "NearlyFull", [SpaceHeld \ \[≤10% free\]], "ok"),
   ("NearlyFull", "Full", [SpaceHeld \ \[0 free\]], "ok"),
   ("Full", "NearlyFull", "SpaceReleased", "back"),
   ("Full", "Closed", "SailingDeparted", "ok")),
  initial: "Open", final: ("Closed",),
))

#selftest[
  #q[Run the four passes on the Manifest. List every gap and its fix.][
    *A:* `BOOKING_RELEASED` and `BOOKING_CANCELLED` both map to `SpaceReleased` (say so). `SAILING_DEPARTED` only moves a *Full* sailing; add Open → Closed and NearlyFull → Closed. \
    *B:* `SpaceHeld` comes from `HoldDeckSpace`; all triggers have senders. \
    *C:* `DECK_NEARLY_FULL` fired by Open → NearlyFull, `DECK_FULL` by NearlyFull → Full. Matched. \
    *D:* Full → NearlyFull fires nothing, but sellers stopped on `DECK_FULL` and must hear that selling can resume: publish `DECK_SPACE_AVAILABLE`. Ask whether NearlyFull → Open is needed.
  ]
  #q[What is the Manifest's consistency boundary?][The free-space count (and lane assignment) and the deck state change together on each `SpaceHeld` / `SpaceReleased`; otherwise the count says 0 free while the state says NearlyFull and a spot sells twice.]
  #q[A CheckedIn booking has no transition when its sailing is cancelled. What do you do, and which L6 step is this?][Add CheckedIn → Cancelled on `SailingCancelled`, update Rules and Failures, keep publishing `BOOKING_CANCELLED`. This is *Iterate*: the models found a gap.]
  #q[A transition fires no outgoing message. Always a gap?][No. Only if another component's behaviour depends on it. CheckedIn → NoShow fires nothing because nobody acts on it.]
]

#summary[
  #table(
    columns: (auto, 1fr),
    table.header[Idea][Remember],
    [Two views], [*Between* (message flow): what a component *exchanges*. *Within* (state machine): what it *owns*. Same events, two questions.],
    [Message flow], [Participants, time top to bottom, direction, kind. *Solid = sync* (sender waits), *dashed = async* (sender moves on), dotted = reply. One diagram per scenario.],
    [Arrow questions], [Does the sender need the answer to continue? What happens to it if the receiver is down?],
    [Coupling], [Count solid arrows out of each participant. Sync chains multiply availability down ($0.995^5 approx 0.975$). Events couple less than commands. The subscriber depends on the publisher's event, not the reverse.],
    [Arrow → ladder], [Sync → responsiveness / consistency → timeout, circuit breaker. Async → fault tolerance, scalability → broker, durable queue, retries.],
    [State machine], [State = persisted status. Transition = business rule. Guard = check before the move. Final = read-only. 3–7 states.],
    [Forbidden moves], [Undrawn = forbidden = validation. Reject without changing state; compensate if money or stock moved; ignore duplicates (idempotent).],
    [Failure paths], [Red transitions = fault tolerance you build. Always draw at least one.],
    [Consistency boundary], [What must succeed or fail together in one transition. *What changes together stays together.* Atomic write across components = merge, or hold + compensation.],
    [Contract], [Reads · Writes (flow) · States · Rules · Failures (state machine) · Consistency boundary.],
    [Reconcile], [A: arrow → transition. B: trigger → arrow (or timer). C: write → transition. D: transition → announced if anyone needs it. Same event names in both views.],
  )
]
