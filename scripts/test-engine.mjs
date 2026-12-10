#!/usr/bin/env node
// Tests for trainer/engine.js: the event-bus simulator, lifecycle legality and the group checker.
// Usage: node scripts/test-engine.mjs   (exits 1 on any failure)
import { readFileSync } from "node:fs";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";
import vm from "node:vm";
import assert from "node:assert/strict";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const ctx = { globalThis: {} };
ctx.globalThis = ctx;
vm.runInNewContext(readFileSync(join(root, "trainer", "engine.js"), "utf8"), ctx, { filename: "engine.js" });
const E = ctx.SDAEngine;
if (!E) { console.error("engine.js did not define SDAEngine"); process.exit(1); }

const tests = [];
const test = (name, fn) => tests.push([name, fn]);

/* ---------- a small bike-share bus: Rental → Payment → Unlock, Analytics listens to the start */
const bike = {
  services: ["Rental", "Payment", "Dock", "Analytics", "Notify"],
  start: { by: "Rental", event: "RIDE_REQUESTED" },
  on: {
    Payment: { RIDE_REQUESTED: { pub: ["DEPOSIT_TAKEN"], does: "Holds a deposit" } },
    Dock: { RIDE_REQUESTED: { pub: ["BIKE_RELEASED"], does: "Unlocks the bike" } },
    Analytics: { RIDE_REQUESTED: { pub: [], does: "Counts demand" } },
    Notify: { BIKE_RELEASED: { pub: [], does: "Texts the rider" }, DEPOSIT_DECLINED: { pub: [], does: "Asks for another card" } },
  },
  failOn: { Payment: { RIDE_REQUESTED: { pub: ["DEPOSIT_DECLINED"], does: "Card declined" } } },
};

test("simulate: happy path publishes in FIFO order", () => {
  const r = E.simulate(bike, "happy");
  assert.deepEqual([...r.published], ["RIDE_REQUESTED", "DEPOSIT_TAKEN", "BIKE_RELEASED"]);
  assert.equal(r.truncated, false);
  assert.deepEqual([...r.steps[0].to], ["Payment", "Dock", "Analytics"]);
});
test("simulate: fail variant overlays failOn; the bug shows (Dock still unlocks)", () => {
  const r = E.simulate(bike, "fail");
  assert.ok(r.published.includes("DEPOSIT_DECLINED"));
  assert.ok(r.actors.includes("Dock"), "Dock subscribed to the request, so it unlocks even on a declined deposit");
});
test("repair: only DEPOSIT_TAKEN keeps the bike locked on a decline and unlocked on success", () => {
  const task = { type: "repair", service: "Dock", from: "RIDE_REQUESTED", options: ["RIDE_REQUESTED", "DEPOSIT_TAKEN", "DEPOSIT_DECLINED", "BIKE_RELEASED"],
    answer: "DEPOSIT_TAKEN", mustAct: [{ variant: "happy", service: "Dock" }], mustNotAct: [{ variant: "fail", service: "Dock" }] };
  assert.deepEqual([...E.traceKey(bike, task).key], ["DEPOSIT_TAKEN"]);
  const fixed = E.simulate(bike, "happy", { service: "Dock", from: "RIDE_REQUESTED", to: "DEPOSIT_TAKEN" });
  assert.deepEqual([...fixed.published], ["RIDE_REQUESTED", "DEPOSIT_TAKEN", "BIKE_RELEASED"]);
});
test("who: subscribers of an event, per variant", () => {
  assert.deepEqual([...E.traceKey(bike, { type: "who", event: "RIDE_REQUESTED" }).key], ["Payment", "Dock", "Analytics"]);
  assert.deepEqual([...E.traceKey(bike, { type: "who", event: "DEPOSIT_DECLINED", variant: "fail" }).key], ["Notify"]);
});
test("outcome: events and services, per variant", () => {
  assert.deepEqual([...E.traceKey(bike, { type: "outcome", variant: "fail", ask: "events" }).key], ["RIDE_REQUESTED", "DEPOSIT_DECLINED", "BIKE_RELEASED"]);
  assert.deepEqual([...E.traceKey(bike, { type: "outcome", variant: "happy", ask: "services" }).key], ["Payment", "Dock", "Analytics", "Notify"]);
});
test("label: arrow kinds come from the arrows", () => {
  const it = { arrows: [{ from: "A", to: "B", msg: "x", kind: "sync" }, { from: "B", to: "C", msg: "Y_DONE", kind: "async" }] };
  assert.deepEqual([...E.traceKey(it, { type: "label" }).key], ["sync", "async"]);
});
test("simulate: a reaction cycle is capped and flagged truncated", () => {
  const loop = { services: ["A", "B"], start: { by: "A", event: "PING_SENT" },
    on: { B: { PING_SENT: { pub: ["PONG_SENT"] } }, A: { PONG_SENT: { pub: ["PING_SENT"] } } } };
  const r = E.simulate(loop, "happy");
  assert.equal(r.truncated, true);
  assert.ok(r.steps.length <= 50);
});

/* ---------- lifecycle */
const life = { states: ["Held", "Paid", "Issued", "Released"], initial: "Held",
  transitions: [{ from: "Held", ev: "PaymentTaken", to: "Paid" }, { from: "Paid", ev: "TicketIssued", to: "Issued" }, { from: "Held", ev: "HoldExpired", to: "Released", fail: true }] };
test("isLegal: drawn transitions are legal, undrawn ones forbidden", () => {
  assert.equal(E.isLegal(life, { from: "Held", ev: "PaymentTaken", to: "Paid" }), true);
  assert.equal(E.isLegal(life, { from: "Held", ev: "TicketIssued", to: "Issued" }), false);
  assert.equal(E.isLegal(life, { from: "Released", ev: "PaymentTaken", to: "Paid" }), false);
});

/* ---------- group checker: a gym-booking catalogue */
const R = (k, data, actor, timing, driver, lf, cg) => ({ k, t: k, data, actor, timing, driver, life: lf, cg });
const gym = {
  bounds: [3, 6],
  resp: [
    R("join", "member", "member", "onboarding", "identity", "account", "identity"),
    R("login", "member", "member", "recurring", "identity", "account", "identity"),
    R("book", "booking", "member", "before_class", "booking_policy", "booking", "booking"),
    R("cancel", "booking", "member", "before_class", "booking_policy", "booking", "booking"),
    R("checkin", "attendance", "staff", "class_start", "front_desk", "visit", "visit"),
    R("bill", "invoice", "finance", "month_end", "billing_rules", "invoice", "invoice"),
  ],
};
const model = { join: "Membership", login: "Membership", book: "Booking", cancel: "Booking", checkin: "Attendance", bill: "Billing" };
test("groupReport: the model grouping is clean", () => {
  const r = E.groupReport(gym, model);
  assert.equal(r.clean, true, JSON.stringify(r));
  assert.equal(r.count, 4);
});
test("groupReport: everything in one component raises an unresolved SPLIT", () => {
  const all = Object.fromEntries(gym.resp.map((x) => [x.k, "Gym"]));
  const r = E.groupReport(gym, all);
  assert.equal(r.comps[0].signal, "SPLIT");
  assert.equal(r.comps[0].resolved, false);
  assert.equal(r.clean, false);
  assert.equal(r.inBounds, false);
});
test("groupReport: splitting a shared lifecycle is fragmentation, and a merge is suggested", () => {
  const r = E.groupReport(gym, { ...model, cancel: "Cancellations" });
  assert.deepEqual([...r.fragmentation], ["booking"]);
  assert.deepEqual([...r.cgSplits], ["booking"]);
  assert.deepEqual([...r.twoWriters], ["booking"]);
  assert.equal(r.merges.length, 1);
  assert.equal(r.clean, false);
});
test("groupReport: SPLIT signal with one lifecycle and one consistency group counts as resolved", () => {
  const it = { bounds: [1, 3], resp: [R("pickup", "rental", "staff", "start", "handover", "rental", "handover"), R("return", "rental", "agent", "end", "fleet_rules", "rental", "handover")] };
  const r = E.groupReport(it, { pickup: "Handover", return: "Handover" });
  assert.equal(r.comps[0].signal, "SPLIT");
  assert.equal(r.comps[0].resolved, true);
  assert.equal(r.clean, true);
});
test("groupReport: names are trimmed and case-insensitive; unassigned keys are reported", () => {
  const r = E.groupReport(gym, { ...model, login: "  membership ", bill: "" });
  assert.equal(r.comps.find((c) => c.name === "Membership").keys.length, 2);
  assert.deepEqual([...r.unassigned], ["bill"]);
  assert.equal(r.clean, false);
});

let failed = 0;
for (const [name, fn] of tests) {
  try { fn(); } catch (e) { failed++; console.error(`✗ ${name}\n   ${e.message}`); }
}
if (failed) { console.error(`\nengine: ${failed} of ${tests.length} tests failed`); process.exit(1); }
console.log(`engine: all ${tests.length} tests passed`);
