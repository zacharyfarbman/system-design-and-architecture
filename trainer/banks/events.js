/*
 * Question bank: Events & behaviour (tab "Events" in trainer/index.html).
 * Lecture 4 (microservices and events), Lecture 7 (message flows, state machines, contracts) and the event-bus
 * and gateway labs: sync vs async, event vs command, choreography vs orchestration, sagas, owning data,
 * subscription bugs, partial failure, sequence diagrams, lifecycles and the consistency boundary.
 * Guides: 02-events-and-microservices (ref EVT §n), 03-events-to-components (ref BEH §n).
 *
 * Questions are original; every scenario is hypothetical. Plain data, registered with SDA.addBank(id, data).
 * Formats: see CONTRIBUTING.md ("Question formats"). After editing, run `node scripts/check-banks.mjs`.
 */
(function () {
  const P = (t, kw, min) => ({ t, kw, min: min || 1 });

  SDA.addBank("events", {
    tab: "Events",
    short: "L4 · L7 · Labs 2–4",
    title: "Events, flows and lifecycles",
    blurb: "Exam question 1 territory: who hears each event, which arrows are sync or async and why, what a saga undoes when a step fails, which subscription causes the bug, and which state changes a component must refuse.",
    formatTitle: "Exam question 1",
    format: [
      ["Given", "An event-driven or microservices case with diagrams"],
      ["Asked", "Read the flow, find the problem, justify the fix"],
      ["Marks", "For the why: coupling, consistency, failure, data ownership"],
      ["Length", "A couple of sentences per template box"],
    ],
    guides: [["02-events-and-microservices", "Events & microservices"], ["03-events-to-components", "Events to components"]],
    topics: [
      ["principles", "Microservice principles"],
      ["data", "Owning data & reading across services"],
      ["saga", "Sagas & compensation"],
      ["sync", "Sync vs async, event vs command"],
      ["coord", "Choreography vs orchestration"],
      ["bus", "Event bus & subscriptions"],
      ["failure", "Gateway & partial failure"],
      ["flow", "Message-flow diagrams"],
      ["life", "State machines & contracts"],
    ],
    recipes: {
      trace: [{ title: "Tracing a bus", steps: ["Start with the first event", "Deliver it to every subscriber, in order", "Queue what each one publishes", "Repeat until the queue is empty", "Then do it again for the failure path"] }],
      life: [{ title: "Judging a state change", steps: ["Find the from-state", "Is there a drawn arrow with that event?", "Does it land on the to-state?", "Is the guard true?", "Not drawn = forbidden"] }],
      case: [{ title: "Every arrow, two questions", steps: ["Must the sender wait for the answer? (sync or async)", "Who owns the data this touches?", "What happens if the receiver is down?", "What does the fix cost?"] }],
    },

    /* ============================================================ RECOGNIZE (mcq) */
    mcq: [
      { id: "ev-m1", topic: "sync", ref: "EVT §6",
        q: "A ride-hailing service publishes <code>DRIVER_ASSIGNED</code>. Which statement about this message is correct?",
        opts: ["It is an event: a past-tense fact; the publisher doesn't know or care who reacts",
          "It is a command: it tells the Notification service to text the rider",
          "It is a query: subscribers use it to ask which driver was assigned",
          "It is synchronous, because the rider must see the driver straight away"],
        a: 0,
        why: "Events are named in the past tense and describe something that already happened. A command (<code>SendDriverText</code>) names one receiver and expects it to act; an event can have zero, one or many subscribers, and adding one doesn't change the publisher. Speed of display has nothing to do with sync vs async." },
    ],

    /* ============================================================ DIAGNOSE (spot) */
    spot: [
      { id: "ev-s1", topic: ["data", "principles"], ref: "EVT §2",
        scenario: "<p>A gym chain splits its monolith into <b>Membership</b>, <b>Classes</b> and <b>Billing</b> services. To ship quickly, all three keep reading and writing the same <code>members</code> table in one shared database. Classes calls Billing synchronously before confirming every class booking, and Billing calls Membership synchronously to check the member is active.</p>",
        items: [
          { t: "A schema change to <code>members</code> by one team can break the other two services: they are not independently deployable.", bad: true, why: "Shared tables couple deployments. Own your data: each service owns its tables and others ask through its API or events." },
          { t: "Booking a class now needs Classes, Billing and Membership all up at once: one failure blocks the booking.", bad: true, why: "A sync chain multiplies availability: three services at 99% give about 97% for the whole call." },
          { t: "Three services can never share any data, so the split is impossible.", bad: false, why: "They can share data. The rule is that one service owns (writes) it and the others read through its API, events or a read model." },
          { t: "Billing can't scale independently, because the <code>members</code> table is the shared bottleneck.", bad: true, why: "The shared database is a single scaling and failure point for all three." },
          { t: "Splitting into services is wrong because a gym is too small for microservices.", bad: false, why: "Maybe so, but that isn't a problem in this scenario. The question is how the split was done, not whether to do it." },
        ],
        takeaway: "Microservices that share a database are a distributed monolith: all the network costs, none of the independence." },
    ],

    /* ============================================================ TRACE */
    trace: [
      { id: "ev-t1", topic: "bus", ref: "EVT §10", mode: "bus",
        title: "Bike share: the unlock bug",
        scenario: "<p>A city bike-share app uses an event bus. When a rider taps <b>Unlock</b>, Rental publishes <code>RIDE_REQUESTED</code>. Payment holds a deposit on the rider's card. Riders report bikes unlocking even when their card was declined.</p>",
        q: "Read the subscriptions, then answer the tasks.",
        services: ["Rental", "Payment", "Dock", "Notify", "Analytics"],
        start: { by: "Rental", event: "RIDE_REQUESTED" },
        on: {
          Payment: { RIDE_REQUESTED: { pub: ["DEPOSIT_HELD"], does: "Holds a $20 deposit" } },
          Dock: { RIDE_REQUESTED: { pub: ["BIKE_RELEASED"], does: "Unlocks the bike" } },
          Notify: { BIKE_RELEASED: { pub: [], does: "Texts “Ride started”" }, DEPOSIT_DECLINED: { pub: [], does: "Texts “Card declined”" } },
          Analytics: { RIDE_REQUESTED: { pub: [], does: "Counts demand by station" } },
        },
        failOn: { Payment: { RIDE_REQUESTED: { pub: ["DEPOSIT_DECLINED"], does: "Card declined: no deposit" } } },
        tasks: [
          { type: "who", event: "RIDE_REQUESTED", why: "Every service with a <code>RIDE_REQUESTED</code> subscription gets it: Payment, Dock and Analytics. The bus delivers to all of them; it doesn't wait for one before the next." },
          { type: "outcome", variant: "fail", ask: "events", why: "On a decline, Payment publishes <code>DEPOSIT_DECLINED</code>, but Dock already reacted to <code>RIDE_REQUESTED</code> and published <code>BIKE_RELEASED</code>. That's the bug: both the decline and the release happen." },
          { type: "repair", service: "Dock", from: "RIDE_REQUESTED", options: ["RIDE_REQUESTED", "DEPOSIT_HELD", "DEPOSIT_DECLINED", "BIKE_RELEASED"], answer: "DEPOSIT_HELD",
            q: "Which event should Dock subscribe to instead, so a bike unlocks only after the deposit is held?",
            mustAct: [{ variant: "happy", service: "Dock" }], mustNotAct: [{ variant: "fail", service: "Dock" }],
            why: "<code>DEPOSIT_HELD</code> only exists when payment succeeded, so Dock reacts only on the happy path. Subscribing to the request is reacting to an intention, not a fact that makes the action safe." },
        ],
        takeaway: "Subscribe to the event that makes your action <i>safe</i>, not the first event that mentions the thing." },
      { id: "ev-t2", topic: ["flow", "sync"], ref: "BEH §2", mode: "flow",
        title: "Clinic booking: label the arrows",
        scenario: "<p>A patient books a physiotherapy slot in a clinic app. The app must show “Booked” or “Slot taken” before the patient leaves the screen. The reminder text and the insurer pre-check can happen later.</p>",
        q: "The numbered arrows are drawn without their style. Decide which must be synchronous.",
        services: ["App", "Booking", "Calendar", "Reminders", "Insurer"],
        arrows: [
          { from: "App", to: "Booking", msg: "BookSlot", kind: "sync", why: "The patient is waiting for a yes or no; the app can't continue without Booking's answer." },
          { from: "Booking", to: "Calendar", msg: "ReserveSlot", kind: "sync", why: "Booking can't answer the patient until it knows the slot is really free: the answer depends on it." },
          { from: "Booking", to: "Reminders", msg: "APPOINTMENT_BOOKED", kind: "async", why: "Nobody waits for the reminder to be scheduled; Booking publishes the fact and moves on." },
          { from: "Booking", to: "Insurer", msg: "APPOINTMENT_BOOKED", kind: "async", why: "The insurer pre-check happens later, so Booking shouldn't be blocked or fail because the insurer is slow." },
        ],
        tasks: [{ type: "label", why: "Ask one question per arrow: does the sender need the answer to carry on? Yes = sync, and you accept the coupling. No = async." }] },
    ],

    /* ============================================================ LIFECYCLE */
    life: [
      { id: "ev-l1", topic: "life", ref: "BEH §5",
        title: "A library hold",
        scenario: "<p>A library's <b>Holds</b> component manages one hold on one book copy.</p>",
        states: ["Requested", "Ready", "Collected", "Expired", "Cancelled"],
        initial: "Requested",
        layout: { Requested: [0, 0], Ready: [1, 0], Collected: [2, 0], Cancelled: [0, 1], Expired: [1, 1] },
        transitions: [
          { from: "Requested", ev: "CopyReturned", to: "Ready" },
          { from: "Ready", ev: "PickedUp", to: "Collected" },
          { from: "Ready", ev: "PickupWindowClosed", to: "Expired", fail: true },
          { from: "Requested", ev: "PatronCancelled", to: "Cancelled", fail: true },
        ],
        candidates: [
          { from: "Requested", ev: "CopyReturned", to: "Ready", why: "Drawn: a returned copy makes the hold ready." },
          { from: "Requested", ev: "PickedUp", to: "Collected", why: "Not drawn: you can't collect a book that isn't on the hold shelf yet." },
          { from: "Ready", ev: "PatronCancelled", to: "Cancelled", why: "Not drawn: once the copy is on the shelf the diagram gives no cancel path. Maybe that's a gap to raise, but as drawn it's forbidden." },
          { from: "Expired", ev: "PickedUp", to: "Collected", why: "Not drawn: an expired hold is a final state; the copy has moved to the next patron." },
          { from: "Ready", ev: "PickupWindowClosed", to: "Expired", why: "Drawn: the failure path when the patron doesn't come." },
        ],
        atomic: { q: "When a hold moves Ready → Collected, which change must happen in the same transaction, inside Holds' consistency boundary?",
          opts: ["The hold's state and the copy's “on hold shelf” flag", "Emailing the patron a receipt", "Updating the monthly circulation report", "Recommending similar books"],
          a: 0, why: "The state and the copy's location must never disagree, so they change together. The receipt, report and recommendations can follow from a <code>HoldCollected</code> event." } },
    ],

    /* ============================================================ DECIDE */
    decide: [
      { id: "ev-d1", topic: "coord", ref: "EVT §7",
        scenario: "<p>An online grocery's checkout must: reserve stock, take payment, book a delivery slot, and undo the earlier steps if a later one fails. Product managers keep asking “where is this order stuck?”.</p>",
        q: "How should the checkout steps be coordinated?",
        opts: [
          { t: "An orchestrator (Checkout) that calls each step in order and runs compensations on failure", v: "best",
            buys: "One place holds the workflow and its state, so “where is it stuck?” has an answer, and compensation order is explicit.",
            costs: "The orchestrator knows every participant and can become a bottleneck or a god service if it starts holding their logic." },
          { t: "Pure choreography: each service reacts to the previous service's event", v: "ok",
            buys: "Loose coupling; new steps can subscribe without touching the others.",
            costs: "The workflow lives nowhere: tracing a stuck order means reading every subscription, and compensations are scattered." },
          { t: "One database transaction across the stock, payment and delivery databases", v: "weak",
            buys: "Simple all-or-nothing semantics, if it worked.",
            costs: "Each service owns its own database, so there's no shared transaction to use; a distributed lock across services kills availability." },
        ],
        why: "With a multi-step business process, compensation and a need to see progress, orchestration earns its coupling. Choreography suits simple fan-out where nobody needs the whole picture." },
    ],

    /* ============================================================ EXPLAIN */
    explain: [
      { id: "ev-e1", topic: "saga", ref: "EVT §4", marks: 3,
        q: "A hotel booking saga reserves a room, then charges the card, then issues a confirmation. The charge fails. Explain what a compensating action is, which one runs here, and why you can't just roll back.",
        points: [
          P("A compensating action is a new business action that semantically undoes an earlier, already-committed step", ["compensat", "undo", "reverse", "cancel"]),
          P("Here: release / cancel the room reservation (the only step that committed)", ["release", "cancel.*(room|reserv)", "free.*room"]),
          P("No rollback because each service committed its own local transaction; there is no ACID transaction spanning the services", ["commit", "local transaction", "no (shared|global|distributed) transaction", "acid", "separate database"]),
        ],
        model: "A compensating action is a new business action that semantically undoes a step that already committed, like a refund undoes a charge. Here only the room reservation committed, so the saga runs “release the room reservation”. You can't roll back because each service committed its own local transaction in its own database; there is no ACID transaction spanning the services, so the undo has to be another forward action." },
    ],

    /* ============================================================ CASE */
    case: [
      { id: "ev-c1", topic: ["bus", "saga", "failure"], ref: "EVT §9", kind: "q1",
        title: "Concert tickets",
        scenario: "<p>A ticketing platform sells seats for concerts. Checkout publishes <code>SEAT_HELD</code> when a fan picks a seat. The flow below is in production.</p>",
        bus: {
          services: ["Checkout", "Payment", "Tickets", "Email", "Fraud"],
          start: { by: "Checkout", event: "SEAT_HELD" },
          on: {
            Payment: { SEAT_HELD: { pub: ["PAYMENT_CAPTURED"], does: "Charges the card" } },
            Tickets: { PAYMENT_CAPTURED: { pub: ["TICKET_ISSUED"], does: "Issues a QR ticket" } },
            Email: { TICKET_ISSUED: { pub: [], does: "Emails the ticket" } },
          },
        },
        q: "The business wants a new <b>Fraud</b> check on every purchase.",
        parts: [
          { q: "Which event should Fraud subscribe to, and does any existing service need to change? Justify.", marks: 3,
            template: "Fraud subscribes to … because … · Services that change: … because …",
            points: [
              P("Subscribe to SEAT_HELD (or PAYMENT_CAPTURED) with a reason tied to when the check must happen", ["seat_held", "payment_captured"]),
              P("No publisher changes: adding a subscriber doesn't touch Checkout or Payment", ["no (existing )?(service|publisher)", "doesn.t (change|touch)", "unchanged", "without changing"]),
              P("Names the benefit: loose coupling / temporal decoupling of the bus", ["loose", "decoupl", "independent"]),
            ],
            model: "Fraud subscribes to SEAT_HELD so it sees every purchase attempt as early as possible. No existing service changes: adding a subscriber doesn't touch Checkout or Payment, which is the loose coupling the bus buys. (If fraud must block the sale, a later step has to wait for a FRAUD_CLEARED event, and then Payment does change.)" },
          { q: "Payment captures the card, then Tickets fails to issue a ticket because the seat map is down. What should happen, and which pattern is this?", marks: 3,
            template: "Pattern: … · Steps that run: … · Why not a rollback: …",
            points: [
              P("Saga with compensation", ["saga", "compensat"]),
              P("Refund the payment and release the seat (the steps that committed)", ["refund", "release"]),
              P("No distributed transaction / each service committed locally", ["local", "commit", "no (shared|global|distributed)", "acid"]),
            ],
            model: "It's a saga, so it compensates: Tickets publishes a failure event, Payment refunds the captured payment and Checkout releases the held seat. You can't roll back, because each service already committed its own local transaction; there's no ACID transaction across them." },
        ] },
    ],

    mock: [
      { id: "ev-mock", title: "Events paper", minutes: 45, mcqMarks: 1, maxShort: 3,
        note: "Multiple choice, short answers and one event case, drawn fresh each time.",
        draw: { mcq: 1, explain: 1, case: 1 } },
    ],
  });
})();
