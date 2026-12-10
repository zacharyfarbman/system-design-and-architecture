#!/usr/bin/env node
// Validate the trainer's question banks without a browser.
// Usage: node scripts/check-banks.mjs [--bank events.js] [--against <other trainer/banks dir>]
//
// Loads every trainer/banks/*.js file into a sandbox with a stub SDA registry, then runs the same rules as
// __selfTest() in trainer/index.html (both call SDAEngine.validateBanks in trainer/engine.js): unique ids,
// known topics, guide refs, option counts, one "best" per decide item, marks = number of points, model answers
// that trigger their own keyword points, trace answers derived by actually running the bus, lifecycle
// candidates with both answers, and group items whose model grouping passes every check.
//
// --against DIR loads another trainer's banks (same addBank format, any registry name) and fails if any
// question text here is identical or near-identical to one there, so content stays original.
import { readFileSync, readdirSync } from "node:fs";
import { join, dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import vm from "node:vm";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const ctx = {};
ctx.globalThis = ctx;
vm.runInNewContext(readFileSync(join(root, "trainer", "engine.js"), "utf8"), ctx, { filename: "engine.js" });
const E = ctx.SDAEngine;

function loadBanks(dir, only) {
  const banks = {};
  const registry = { banks, addBank(id, data) { banks[id] = Object.assign({ id, topics: [], scenarios: {}, mcq: [], spot: [], trace: [], life: [], group: [], decide: [], explain: [], case: [], mock: [] }, data); } };
  for (const f of readdirSync(dir).filter((f) => f.endsWith(".js") && (!only || f === only)).sort()) {
    vm.runInNewContext(readFileSync(join(dir, f), "utf8"), { SDA: registry, BIS: registry, DSA: registry, WPP: registry }, { filename: f });
  }
  return banks;
}
const plain = (html) => String(html || "").replace(/<[^>]+>/g, " ").replace(/&amp;/g, "&").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&nbsp;/g, " ");

const bi = process.argv.indexOf("--bank"); // --bank events.js checks just that file
const banks = loadBanks(join(root, "trainer", "banks"), bi > -1 ? process.argv[bi + 1] : null);
const { problems, warnings, counts } = E.validateBanks(banks, { plain });
for (const [tab, c] of Object.entries(counts)) console.log(`${tab}: ` + Object.entries(c).map(([k, n]) => `${k} ${n}`).join(", "));

/* originality check against another trainer's banks */
const ai = process.argv.indexOf("--against");
if (ai > -1) {
  const other = loadBanks(resolve(process.argv[ai + 1]));
  const norm = (s) => plain(s).toLowerCase().replace(/[^a-z0-9 ]+/g, " ").replace(/\s+/g, " ").trim();
  const grams = (s) => { const w = norm(s).split(" "); const g = new Set(); for (let i = 0; i + 4 < w.length; i++) g.add(w.slice(i, i + 5).join(" ")); return g; };
  const texts = (b) => {
    const out = [];
    for (const k of E.ITEM_KEYS) for (const q of b[k] || []) {
      for (const t of [q.q, q.scenario, q.model, q.why, ...(q.opts || []).map((o) => (typeof o === "string" ? o : o.t)), ...(q.parts || []).flatMap((p) => [p.q, p.model])]) if (t && norm(t).split(" ").length >= 8) out.push([q.id, t]);
    }
    return out;
  };
  const theirs = Object.values(other).flatMap(texts).map(([id, t]) => [id, grams(t), norm(t)]);
  let checked = 0;
  for (const b of Object.values(banks)) for (const [id, t] of texts(b)) {
    checked++;
    const g = grams(t), n = norm(t);
    for (const [oid, og, on] of theirs) {
      if (n === on) { problems.push(`${id}: identical text to ${oid}`); break; }
      let shared = 0; for (const x of g) if (og.has(x)) shared++;
      if (g.size >= 4 && shared / g.size > 0.35) { problems.push(`${id}: ${Math.round((shared / g.size) * 100)}% of its 5-word phrases appear in ${oid}`); break; }
    }
  }
  console.log(`originality: ${checked} texts compared with ${theirs.length} in ${process.argv[ai + 1]}`);
}

for (const w of warnings) console.log("warning: " + w);
if (problems.length) { console.error(`\n${problems.length} problem(s):\n  ` + problems.join("\n  ")); process.exit(1); }
console.log("all banks OK");
