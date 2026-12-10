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

  /* ---------------------------------------------------------------- bank validation */
  // Used by __selfTest() in the browser and by scripts/check-banks.mjs. opts.plain strips HTML.
  const ITEM_KEYS = ["mcq", "spot", "trace", "life", "group", "decide", "explain", "case"];
  const TRACE_TYPES = ["who", "outcome", "label", "repair"];
  // events are facts: past tense. These first words mark a command, not an event.
  const IMPERATIVE = /^(create|send|charge|place|update|delete|process|start|check|get|set|make|do|run|book|issue|reserve|notify|validate|calculate|request|cancel|confirm|approve|assign|release|refund|ship|pay|authori[sz]e|register|submit|open|close|record|order)$/i;
  function eventProblem(name) {
    if (!/^[A-Z][A-Za-z0-9_]*$/.test(name)) return "event names are UPPER_SNAKE or PascalCase";
    const words = name.includes("_") ? name.split("_") : name.match(/[A-Z][a-z0-9]*/g) || [name];
    // ORDER_PLACED is a fact (it has a past-tense word); PLACE_ORDER is a command
    const past = words.some((w) => /(ED|EN)$/i.test(w) || /^(sent|paid|held|sold|made|set|put|left|lost|found|kept|built|read|won|done|bought|met|run|shut)$/i.test(w));
    if (IMPERATIVE.test(words[0]) && !past) return "starts with a command verb (events are past-tense facts)";
    return null;
  }
  function detect(text, points) {
    return points.map((p) => p.kw.filter((k) => { try { return new RegExp(k, "i").test(text); } catch (e) { return false; } }).length >= (p.min || 1));
  }
  function validateBanks(banks, opts) {
    const plain = (opts && opts.plain) || ((s) => String(s || "").replace(/<[^>]+>/g, " "));
    const problems = [];
    const warnings = [];
    const seen = new Set();
    const counts = {};
    for (const [tab, b] of Object.entries(banks)) {
      const bad = (id, msg) => problems.push(`${tab} ${id}: ${msg}`);
      const keys = new Set((b.topics || []).map((t) => t[0]));
      const topicsOf = (q) => (Array.isArray(q.topic) ? q.topic : [q.topic]);
      for (const k of ITEM_KEYS) for (const q of b[k] || []) {
        if (!q.id) { bad("?", `${k} item without id`); continue; }
        if (seen.has(q.id)) bad(q.id, "duplicate id");
        seen.add(q.id);
        if (q.topic == null || !topicsOf(q).every((t) => keys.has(t))) bad(q.id, `unknown topic ${JSON.stringify(q.topic)}`);
        if (!q.ref) bad(q.id, "missing guide ref");
        if (q.scn && !(b.scenarios || {})[q.scn]) bad(q.id, `unknown scenario ${q.scn}`);
      }
      for (const q of b.mcq || []) if (!q.q || !q.why || !q.opts || q.opts.length !== 4 || !(q.a >= 0 && q.a < 4)) bad(q.id, "mcq needs q, why, 4 options and a valid answer index");
      for (const q of b.spot || []) {
        if (!q.scenario || !q.items || q.items.length < 4 || !q.items.some((x) => x.bad) || !q.items.some((x) => !x.bad)) bad(q.id, "spot needs a scenario and ≥4 items with both real problems and red herrings");
        if ((q.items || []).some((x) => !x.why)) bad(q.id, "spot item without why");
      }
      for (const q of b.decide || []) {
        if (q.opts.filter((o) => o.v === "best").length !== 1) bad(q.id, "decide needs exactly one best");
        if (q.opts.length < 3 || q.opts.length > 4) bad(q.id, "decide needs 3–4 options");
        if (q.opts.some((o) => !["best", "ok", "weak"].includes(o.v) || !o.buys || !o.costs)) bad(q.id, "decide option needs v, buys and costs");
        if (!q.why || !q.q) bad(q.id, "decide needs q and why");
      }
      const checkPoints = (id, points, marks, model) => {
        if (!Array.isArray(points) || points.length !== marks) { bad(id, `marks (${marks}) ≠ points (${(points || []).length})`); return; }
        for (const p of points) for (const k of p.kw) { try { new RegExp(k, "i"); } catch (e) { bad(id, `bad regex ${k}`); } }
        detect(plain(model), points).forEach((ok, i) => { if (!ok) bad(id, `model answer doesn't trigger point ${i + 1}: "${plain(points[i].t).trim()}"`); });
      };
      for (const q of b.explain || []) { if (!q.q) bad(q.id, "explain needs q"); checkPoints(q.id, q.points, q.marks, q.model); }
      for (const q of b.case || []) {
        if (!q.scenario || !q.parts || !q.parts.length) { bad(q.id, "case needs a scenario and parts"); continue; }
        if (q.kind && !["q1", "q23"].includes(q.kind)) bad(q.id, `unknown case kind ${q.kind}`);
        q.parts.forEach((p, i) => { if (!p.q) bad(q.id, `part ${i + 1} needs q`); checkPoints(`${q.id}(${"abcdefgh"[i]})`, p.points, p.marks, p.model); });
        if (q.flow && (!Array.isArray(q.flow.arrows) || q.flow.arrows.some((a) => !q.flow.services.includes(a.from) || !q.flow.services.includes(a.to) || !["sync", "async"].includes(a.kind)))) bad(q.id, "case flow: arrows need from/to services and kind sync|async");
        if (q.bus) {
          if (!q.bus.start || !q.bus.services.includes(q.bus.start.by)) bad(q.id, "case bus: start.by must be a service");
          else if (simulate(q.bus, "happy").truncated || (q.bus.failOn && simulate(q.bus, "fail").truncated)) bad(q.id, "case bus never settles");
        }
        if (q.life && (!q.life.states.includes(q.life.initial) || q.life.transitions.some((t) => !q.life.states.includes(t.from) || !q.life.states.includes(t.to)))) bad(q.id, "case life: transitions must use declared states");
      }
      for (const q of b.trace || []) {
        if (!Array.isArray(q.services) || q.services.length < 2) { bad(q.id, "trace needs ≥2 services"); continue; }
        if (!q.q) bad(q.id, "trace needs q");
        if (!["bus", "flow"].includes(q.mode)) bad(q.id, "trace mode must be bus or flow");
        if (!Array.isArray(q.tasks) || !q.tasks.length) { bad(q.id, "trace needs tasks"); continue; }
        const needsSim = q.tasks.some((t) => t.type !== "label");
        if (needsSim) {
          if (!q.start || !q.services.includes(q.start.by)) { bad(q.id, "trace start.by must be a service"); continue; }
          for (const svc of Object.keys(Object.assign({}, q.on, q.failOn))) if (!q.services.includes(svc)) bad(q.id, `reaction for unknown service ${svc}`);
          const evs = new Set([q.start.event]);
          for (const m of [q.on || {}, q.failOn || {}]) for (const svc of Object.values(m)) for (const [ev, r] of Object.entries(svc)) { evs.add(ev); if (r) (r.pub || []).forEach((p) => evs.add(p)); }
          for (const ev of evs) { const pr = eventProblem(ev); if (pr) bad(q.id, `event ${ev}: ${pr}`); }
          for (const v of ["happy"].concat(q.failOn ? ["fail"] : [])) if (simulate(q, v).truncated) bad(q.id, `${v} run never settles (reaction cycle)`);
        }
        for (const t of q.tasks) {
          if (!TRACE_TYPES.includes(t.type)) { bad(q.id, `unknown trace task ${t.type}`); continue; }
          if (!t.why) bad(q.id, `${t.type} task needs why`);
          if (t.type === "label") {
            if (!Array.isArray(q.arrows) || !q.arrows.length) bad(q.id, "label task needs arrows");
            else if (q.arrows.some((a) => !["sync", "async"].includes(a.kind) || !a.why || !q.services.includes(a.from) || !q.services.includes(a.to))) bad(q.id, "every arrow needs from/to services, kind sync|async and why");
            continue;
          }
          if (t.variant === "fail" && !q.failOn) bad(q.id, `${t.type} task asks for the fail variant but there is no failOn`);
          if (t.type === "outcome" && !["events", "services"].includes(t.ask)) bad(q.id, "outcome task ask must be events or services");
          const key = traceKey(q, t).key;
          if (t.type === "who" && !key.length) bad(q.id, `nobody subscribes to ${t.event}`);
          if (t.type === "repair") {
            if (!t.q || !q.services.includes(t.service) || !(t.options || []).includes(t.from)) bad(q.id, "repair needs q, a service and options that include its current event");
            if (key.length !== 1 || key[0] !== t.answer) bad(q.id, `repair: exactly one option must satisfy the rules, and it must be the answer (got ${JSON.stringify(key)})`);
          }
        }
      }
      for (const q of b.life || []) {
        const st = new Set(q.states || []);
        if (!st.has(q.initial)) bad(q.id, "life needs an initial state from states");
        if ((q.transitions || []).some((t) => !st.has(t.from) || !st.has(t.to) || !t.ev)) bad(q.id, "every transition needs from, ev, to from states");
        const c = q.candidates || [];
        if (c.length < 4 || !c.some((x) => isLegal(q, x)) || !c.some((x) => !isLegal(q, x))) bad(q.id, "life needs ≥4 candidates, both allowed and forbidden");
        if (c.some((x) => !x.why || !st.has(x.from) || !st.has(x.to))) bad(q.id, "every candidate needs why and real states");
        if (q.atomic && (!q.atomic.q || !q.atomic.why || (q.atomic.opts || []).length !== 4 || !(q.atomic.a >= 0 && q.atomic.a < 4))) bad(q.id, "atomic needs q, why, 4 options and a valid answer");
      }
      for (const q of b.group || []) {
        const rs = q.resp || [];
        if (rs.length < 5) bad(q.id, "group needs ≥5 responsibilities");
        const ks = rs.map((r) => r.k);
        if (new Set(ks).size !== ks.length) bad(q.id, "duplicate responsibility key");
        if (rs.some((r) => ["k", "t", "data", "actor", "timing", "driver", "life", "cg"].some((f) => !r[f]))) bad(q.id, "every responsibility needs k, t, data, actor, timing, driver, life, cg");
        if (!q.scenario || !Array.isArray(q.bounds)) bad(q.id, "group needs a scenario and bounds");
        for (const [nm, g] of [["start", q.start], ["model", q.model]]) if (!g || ks.some((k) => !String(g[k] || "").trim())) bad(q.id, `${nm} grouping must assign every responsibility`);
        if (q.model) {
          const rep = groupReport(q, q.model);
          if (!rep.clean) bad(q.id, `model grouping is not clean: ${JSON.stringify({ unresolved: rep.comps.filter((x) => x.signal === "SPLIT" && !x.resolved).map((x) => x.name), frag: rep.fragmentation, cg: rep.cgSplits, writers: rep.twoWriters, merges: rep.merges, count: rep.count })}`);
          for (const c of rep.comps) if (!(q.modelWhy || {})[c.name]) bad(q.id, `modelWhy missing for ${c.name}`);
        }
        if (q.start && groupReport(q, q.start).clean) bad(q.id, "start grouping is already clean: nothing to fix");
        if (!q.tradeoff) bad(q.id, "group needs a tradeoff question");
        else checkPoints(q.id + "(trade-off)", q.tradeoff.points, q.tradeoff.marks, q.tradeoff.model);
      }
      for (const m of b.mock || []) {
        if (seen.has(m.id)) bad(m.id, "duplicate mock id");
        seen.add(m.id);
        const shorts = (b.explain || []).filter((q) => q.marks <= (m.maxShort || 3)).length;
        if ((m.draw.mcq || 0) > (b.mcq || []).length || (m.draw.explain || 0) > shorts || (m.draw.case || 0) > (b.case || []).length) bad(m.id, "mock draws more than the bank holds");
        for (const [k, n] of Object.entries(m.draw.kind || {})) if ((b.case || []).filter((q) => q.kind === k).length < n) bad(m.id, `mock draws ${n} ${k} cases but the bank has fewer`);
      }
      for (const [k, name] of b.topics || []) if (!ITEM_KEYS.some((lv) => (b[lv] || []).some((q) => topicsOf(q).includes(k)))) warnings.push(`${tab}: topic "${name}" has no items`);
      counts[tab] = Object.fromEntries(ITEM_KEYS.concat("mock").map((k) => [k, (b[k] || []).length]));
    }
    return { problems, warnings, counts };
  }

  root.SDAEngine = { simulate, traceKey, checkInvariant, isLegal, groupReport, reactions, subscribers, detect, validateBanks, eventProblem, ITEM_KEYS, MAX_DELIVERIES };
})(typeof window !== "undefined" ? window : globalThis);
