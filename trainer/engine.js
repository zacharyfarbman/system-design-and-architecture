/*
 * The trainer's pure logic, shared by the browser (trainer/index.html) and the Node checks
 * (scripts/check-banks.mjs, scripts/test-engine.mjs). No DOM, no state: data in, data out.
 *
 *   simulate(item, variant, override)  run an event-bus scenario, first in, first out
 *   traceKey(item, task)               the right answer for a Trace task, derived from the data
 *   checkInvariant(item, task, choice) does a repaired subscription satisfy the task's rules?
 *   isLegal(item, cand)                is (from, ev, to) a drawn transition of the state machine?
 *   groupReport(item, assign)          the 3-Question Test plus lifecycle / consistency / data checks
 *
 * Formats are documented in CONTRIBUTING.md ("Question formats").
 */
(function (root) {
  "use strict";
  const MAX_DELIVERIES = 50;
  const uniq = (arr) => arr.filter((x, i) => arr.indexOf(x) === i);

  /* ---------------------------------------------------------------- event bus */
  // item.on[service][EVENT] = { pub: [EVENT…], does: "text" }; variant "fail" overlays item.failOn
  // (a value of null there removes the subscription). override = { service, from, to } moves one
  // service's reaction from event `from` to event `to` (the "repair the subscription" task).
  function reactions(item, variant, override) {
    const out = {};
    for (const [svc, evs] of Object.entries(item.on || {})) out[svc] = Object.assign({}, evs);
    if (variant === "fail" && item.failOn) {
      for (const [svc, evs] of Object.entries(item.failOn)) {
        out[svc] = out[svc] || {};
        for (const [ev, r] of Object.entries(evs)) { if (r === null) delete out[svc][ev]; else out[svc][ev] = r; }
      }
    }
    if (override && override.from !== override.to) {
      const svc = out[override.service] || {};
      const r = svc[override.from];
      if (r) { delete svc[override.from]; svc[override.to] = r; }
      out[override.service] = svc;
    }
    return out;
  }
  function subscribers(item, rx, event) {
    return (item.services || []).filter((s) => rx[s] && rx[s][event] != null);
  }
  function simulate(item, variant, override) {
    const rx = reactions(item, variant || "happy", override || null);
    const steps = [];
    const queue = [{ event: item.start.event, by: item.start.by }];
    let truncated = false;
    while (queue.length) {
      if (steps.length >= MAX_DELIVERIES) { truncated = true; break; }
      const { event, by } = queue.shift();
      const to = subscribers(item, rx, event);
      const acts = to.map((s) => { const r = rx[s][event]; return { service: s, does: r.does || "", pub: (r.pub || []).slice() }; });
      steps.push({ event, by, to, acts });
      for (const a of acts) for (const p of a.pub) queue.push({ event: p, by: a.service });
    }
    const published = uniq(steps.map((s) => s.event));
    const actors = uniq([].concat(...steps.map((s) => s.to)));
    return { steps, published, actors, truncated };
  }
  function checkInvariant(item, task, choice) {
    const ov = { service: task.service, from: task.from, to: choice };
    const run = {};
    const sim = (variant) => (run[variant] = run[variant] || simulate(item, variant, ov));
    for (const c of task.mustAct || []) if (!sim(c.variant).actors.includes(c.service)) return false;
    for (const c of task.mustNotAct || []) if (sim(c.variant).actors.includes(c.service)) return false;
    for (const c of task.mustPublish || []) if (!sim(c.variant).published.includes(c.event)) return false;
    for (const c of task.mustNotPublish || []) if (sim(c.variant).published.includes(c.event)) return false;
    return true;
  }
  function traceKey(item, task) {
    switch (task.type) {
      case "who": return { kind: "set", key: subscribers(item, reactions(item, task.variant || "happy"), task.event) };
      case "outcome": {
        const r = simulate(item, task.variant || "happy");
        return { kind: "set", key: task.ask === "services" ? r.actors : r.published };
      }
      case "label": return { kind: "list", key: (item.arrows || []).map((a) => a.kind) };
      case "repair": return { kind: "one", key: (task.options || []).filter((o) => checkInvariant(item, task, o)) };
      default: return { kind: "none", key: [] };
    }
  }

  /* ---------------------------------------------------------------- lifecycle */
  function isLegal(item, cand) {
    return (item.transitions || []).some((t) => t.from === cand.from && t.ev === cand.ev && t.to === cand.to);
  }

  /* ---------------------------------------------------------------- grouping */
  // assign: { respKey: componentName }. Names are trimmed and compared case-insensitively;
  // the first spelling seen is the one shown.
  const distinct = (rs, f) => uniq(rs.map((r) => r[f])).length;
  function yesCount(rs) {
    return (distinct(rs, "timing") > 1 ? 1 : 0) + (distinct(rs, "actor") > 1 ? 1 : 0) + (distinct(rs, "driver") > 1 ? 1 : 0);
  }
  function groupReport(item, assign) {
    const resp = item.resp || [];
    const groups = new Map(); // norm -> { name, rs }
    const unassigned = [];
    for (const r of resp) {
      const raw = String((assign || {})[r.k] == null ? "" : assign[r.k]).trim();
      if (!raw) { unassigned.push(r.k); continue; }
      const norm = raw.toLowerCase();
      if (!groups.has(norm)) groups.set(norm, { name: raw, rs: [] });
      groups.get(norm).rs.push(r);
    }
    const comps = [...groups.values()].map(({ name, rs }) => {
      const yes = yesCount(rs);
      const oneLife = distinct(rs, "life") === 1;
      const oneCg = distinct(rs, "cg") === 1;
      const signal = yes >= 2 ? "SPLIT" : "KEEP";
      return { name, keys: rs.map((r) => r.k), yes, signal, oneLife, oneCg, resolved: signal === "SPLIT" && oneLife && oneCg };
    });
    const spread = (field) => uniq(resp.map((r) => r[field])).filter((v) => comps.filter((c) => c.keys.some((k) => resp.find((r) => r.k === k)[field] === v)).length > 1);
    const fragmentation = spread("life");
    const cgSplits = spread("cg");
    const twoWriters = spread("data");
    const merges = [];
    const byName = (c) => c.keys.map((k) => resp.find((r) => r.k === k));
    for (let i = 0; i < comps.length; i++) for (let j = i + 1; j < comps.length; j++) {
      const u = byName(comps[i]).concat(byName(comps[j]));
      if (yesCount(u) <= 1 && distinct(u, "life") === 1 && distinct(u, "cg") === 1) merges.push([comps[i].name, comps[j].name]);
    }
    const [lo, hi] = item.bounds || [1, Infinity];
    const count = comps.length;
    const inBounds = count >= lo && count <= hi;
    const unresolved = comps.filter((c) => c.signal === "SPLIT" && !c.resolved).length;
    const clean = !unassigned.length && !unresolved && !fragmentation.length && !cgSplits.length && !twoWriters.length && !merges.length && inBounds;
    return { comps, fragmentation, cgSplits, twoWriters, merges, count, inBounds, unassigned, clean };
  }

  root.SDAEngine = { simulate, traceKey, checkInvariant, isLegal, groupReport, reactions, subscribers, MAX_DELIVERIES };
})(typeof window !== "undefined" ? window : globalThis);
