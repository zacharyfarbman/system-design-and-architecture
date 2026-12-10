#!/usr/bin/env node
// Browser smoke test for the trainer: serves the repo, opens trainer/index.html?selftest in headless
// Chromium, fails on any bank problem, then walks every tab and level, opens every item, presses its
// check button, and repeats in light and dark mode at 1280 px and 390 px wide. Fails on console errors
// and on a page wider than the phone screen.
//
// Usage: node scripts/selftest.mjs [--shots docs/images]
// Needs Playwright: `npm i -D playwright` (or point PW_MODULE at playwright-core's index.mjs) and a
// Chromium it can launch (CHROME=/path/to/chrome overrides the one Playwright installed).
import { createServer } from "node:http";
import { readFile } from "node:fs/promises";
import { join, dirname, extname, normalize } from "node:path";
import { fileURLToPath } from "node:url";
import { existsSync, readdirSync } from "node:fs";
import { homedir } from "node:os";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const { chromium } = await import(process.env.PW_MODULE || "playwright");
const shotsAt = process.argv.indexOf("--shots");
const shots = shotsAt > -1 ? join(root, process.argv[shotsAt + 1]) : null;

const TYPES = { ".html": "text/html", ".js": "text/javascript", ".pdf": "application/pdf", ".png": "image/png", ".css": "text/css" };
const server = createServer(async (req, res) => {
  const p = normalize(decodeURIComponent(new URL(req.url, "http://x").pathname)).replace(/^(\.\.[/\\])+/, "");
  try { const body = await readFile(join(root, p)); res.writeHead(200, { "content-type": TYPES[extname(p)] || "application/octet-stream" }); res.end(body); }
  catch { res.writeHead(404); res.end("not found"); }
});
await new Promise((r) => server.listen(0, "127.0.0.1", r));
const base = `http://127.0.0.1:${server.address().port}/trainer/index.html`;

function findChrome() {
  if (process.env.CHROME) return process.env.CHROME;
  const cache = join(homedir(), "Library", "Caches", "ms-playwright");
  if (!existsSync(cache)) return undefined;
  for (const d of readdirSync(cache).filter((d) => d.startsWith("chromium_headless_shell")).sort().reverse()) {
    for (const sub of readdirSync(join(cache, d))) { const exe = join(cache, d, sub, "chrome-headless-shell"); if (existsSync(exe)) return exe; }
  }
  return undefined;
}
const browser = await chromium.launch({ executablePath: findChrome() });
const failures = [];
const fail = (m) => { failures.push(m); console.error("✗ " + m); };

/* 1. bank self-test */
{
  const page = await browser.newPage();
  await page.goto(base + "?selftest");
  const rep = JSON.parse(await page.textContent("#selftest"));
  for (const p of rep.structure) fail("bank: " + p);
  console.log("banks:", Object.entries(rep.counts).map(([t, c]) => `${t} ${Object.values(c).reduce((a, n) => a + n, 0)}`).join(", "));
  await page.close();
}

/* 2. walk every route */
for (const [w, hgt] of [[1280, 900], [390, 844]]) for (const theme of ["light", "dark"]) {
  const ctx = await browser.newContext({ viewport: { width: w, height: hgt } });
  await ctx.addInitScript((t) => { try { localStorage.setItem("sda-trainer:theme", t); } catch (e) { /* ignore */ } }, theme);
  const page = await ctx.newPage();
  const tag = `${w}px ${theme}`;
  page.on("pageerror", (e) => fail(`${tag}: page error ${e.message}`));
  page.on("console", (m) => { if (m.type() === "error") fail(`${tag}: console ${m.text()}`); });
  await page.goto(base);
  const tabs = await page.evaluate(() => window.SDA.order.filter((t) => window.SDA.banks[t]));
  const wide = async (where) => { const sw = await page.evaluate(() => document.documentElement.scrollWidth); if (sw > w + 1) fail(`${tag} ${where}: page is ${sw}px wide`); };
  await wide("home");
  if (shots && w === 1280 && theme === "light") await page.screenshot({ path: join(shots, "trainer-home.png") });
  for (const tab of tabs) {
    await page.goto(`${base}#${tab}`); await wide(tab);
    const levels = await page.evaluate((t) => ["mcq", "spot", "trace", "life", "group", "decide", "explain", "case", "mock"].filter((k) => (window.SDA.banks[t][k] || []).length), tab);
    for (const lv of levels) {
      await page.goto(`${base}#${tab}/${lv}`);
      if (lv === "mock") { await wide(`${tab}/mock`); continue; }
      const n = await page.locator(".dots button").count();
      for (let i = 0; i < Math.max(n, 1); i++) {
        if (n) await page.locator(".dots button").nth(i).click();
        const where = `${tab}/${lv} #${i + 1}`;
        if (await page.locator(".sheet").count() === 0) { fail(`${where}: no question sheet`); continue; }
        await wide(where);
        /* answer something, then press the level's check button */
        if (lv === "explain" || lv === "case") await page.locator("textarea.paper").first().fill("A placeholder answer about data, events and coupling.");
        if (lv === "mcq" || lv === "decide") { await page.locator(".opt").first().click(); }
        else {
          const btn = page.locator(".sheet .actions .btn.primary").first();
          if (await btn.count()) await btn.click();
        }
        await wide(where + " (checked)");
        if (shots && w === 1280 && theme === "light" && lv === "trace" && i === 0 && tab === "events") await page.locator(".sheet").first().screenshot({ path: join(shots, "trainer-trace.png") });
      }
    }
  }
  await ctx.close();
}
await browser.close();
server.close();
if (failures.length) { console.error(`\nselftest: ${failures.length} failure(s)`); process.exit(1); }
console.log("selftest: every route renders in light and dark at 1280 px and 390 px with no errors");
