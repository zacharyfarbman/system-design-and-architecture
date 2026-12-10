/*
 * Question bank: Requirements to components (tab "Components" in trainer/index.html).
 * Lecture 6 (gather → translate → decompose → decide → iterate), the boundary-refactoring lab's 3-Question Test,
 * and the project: measurable requirements, characteristics, the three lenses, grouping by data and change,
 * boundaries and granularity, story ownership, tactics and ADRs, KEEP / SPLIT / MERGE.
 * Guides: 01-requirements-to-components (ref REQ §n), 04-boundary-refactoring (ref BND §n).
 *
 * Questions are original; every scenario is hypothetical. Plain data, registered with SDA.addBank(id, data).
 * Formats: see CONTRIBUTING.md ("Question formats"). After editing, run `node scripts/check-banks.mjs`.
 */
(function () {
  const P = (t, kw, min) => ({ t, kw, min: min || 1 });
  const R = (k, t, data, actor, timing, driver, life, cg) => ({ k, t, data, actor, timing, driver, life, cg });

  SDA.addBank("components", {
    tab: "Components",
    short: "L6 · Lab 5 · Project",
    title: "Requirements to components",
    blurb: "Exam questions 2 and 3: find the responsibilities in a situation, group them into components by the data they own and what changes them, and say why: the evidence for every boundary and the price you pay for it.",
    formatTitle: "Exam questions 2–3",
    format: [
      ["Given", "A situation, like the project"],
      ["Asked", "Responsibilities, components, and why"],
      ["Marks", "Mostly for the why: data, change, lifecycle, characteristic, cost"],
      ["Length", "A couple of sentences per template box"],
    ],
    guides: [["01-requirements-to-components", "Requirements to components"], ["04-boundary-refactoring", "Boundary refactoring"]],
    topics: [
      ["pipeline", "The five-step pipeline"],
      ["reqs", "Measurable requirements"],
      ["ilities", "Characteristics (-ilities)"],
      ["lenses", "Finding responsibilities"],
      ["grouping", "Grouping by data & change"],
      ["bounds", "Boundaries & granularity"],
      ["test3", "The 3-Question Test"],
      ["ksm", "KEEP / SPLIT / MERGE"],
      ["adr", "Tactics, trade-offs & ADRs"],
    ],

    group: [
      { id: "co-g1", topic: ["grouping", "test3", "ksm"], ref: "BND §3",
        title: "Climbing gym",
        scenario: "<p>A climbing gym wants software for members, front-desk staff and the finance office. Members sign up and manage their profile, book belay classes and cancel bookings. Staff check members in at the door and log waivers. Finance runs monthly membership billing.</p>",
        bounds: [3, 5],
        resp: [
          R("signup", "Sign up a new member", "member", "member", "onboarding", "identity_rules", "account", "account"),
          R("profile", "Update profile and emergency contact", "member", "member", "any_time", "identity_rules", "account", "account"),
          R("book", "Book a belay class seat", "booking", "member", "before_class", "class_policy", "booking", "booking"),
          R("cancel", "Cancel a booking (free up to 24 h before)", "booking", "member", "before_class", "class_policy", "booking", "booking"),
          R("checkin", "Check a member in at the door", "visit", "staff", "at_arrival", "front_desk", "visit", "visit"),
          R("waiver", "Record the signed waiver for a visit", "visit", "staff", "at_arrival", "front_desk", "visit", "visit"),
          R("bill", "Charge the monthly membership fee", "invoice", "finance", "month_end", "billing_rules", "invoice", "invoice"),
        ],
        start: { signup: "Members", profile: "Members", book: "Members", cancel: "Members", checkin: "Front desk", waiver: "Front desk", bill: "Finance" },
        model: { signup: "Membership", profile: "Membership", book: "Bookings", cancel: "Bookings", checkin: "Visits", waiver: "Visits", bill: "Billing" },
        modelWhy: {
          Membership: "Owns <b>member</b> data. Both responsibilities share one lifecycle (the account) and change with identity rules.",
          Bookings: "Owns <b>booking</b> data. Book and cancel are one lifecycle: splitting them would make every cancellation a cross-component call.",
          Visits: "Owns <b>visit</b> data. Check-in and waiver must agree on the same visit, so they share a consistency boundary.",
          Billing: "Owns <b>invoice</b> data, runs at month end and changes with billing rules: different timing, users and drivers from everything else.",
        },
        tradeoff: { q: "The first draft grouped by who uses the system (Members, Front desk, Finance). In two sentences, why is that weaker than your grouping, and what does yours cost?", marks: 3,
          points: [
            P("Grouping by actor mixes data with different lifecycles / change drivers (member account vs bookings)", ["actor", "user", "who uses"]),
            P("Group by the data owned and what changes it", ["data", "change"]),
            P("Cost: more components, so more contracts/calls/events between them (e.g. booking needs member status)", ["more (components|contracts|calls)", "cost", "coordinat", "event"]),
          ],
          model: "Grouping by actor put the member account and bookings in one component even though they have different lifecycles and change for different reasons (identity rules vs class policy). Grouping by the data each component owns and what changes it keeps each change local. The cost is more components and contracts: Bookings now needs Membership's status through a call or an event." } },
    ],

    mock: [],
  });
})();
