#!/usr/bin/env node
// psi-report.mjs — READ-ONLY. Measures a live page with Google PageSpeed Insights (or Lighthouse) and prints the
// evidence the speed-optimize command works from: median score + metrics, the LCP element, the LCP breakdown,
// the report's own opportunity list ranked by score impact, third-party cost, and real-user field data.
//
//   node psi-report.mjs --url=https://example.com/ [--url=...] [--strategy=mobile|desktop|both] [--runs=3] [--out=DIR]
//                       [--source=auto|psi|lighthouse]
//   node psi-report.mjs --file=run1.json [--file=run2.json ...]          (saved Lighthouse / PSI JSON, one page)
//   node psi-report.mjs --status                                         (which measuring sources are ready)
//
// Sources: auto (default) = PageSpeed API; if its quota is used up and Lighthouse is installed, switch to Lighthouse
// for the whole measurement (never mix sources in one comparison). An API key is OPTIONAL: env PSI_API_KEY, or the
// file saved by set-psi-key.sh. The key is sent in a header and never printed.
// Needs Node 20+ (built-in fetch). No dependencies. Changes nothing except writing raw JSON to --out if given.

import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const args = { urls: [], files: [], strategy: 'both', runs: 3, out: null, source: 'auto', status: false };
for (const a of process.argv.slice(2)) {
  const [k, ...rest] = a.replace(/^--/, '').split('=');
  const v = rest.join('=');
  if (k === 'url') args.urls.push(v);
  else if (k === 'file') args.files.push(v);
  else if (k === 'strategy') args.strategy = v;
  else if (k === 'runs') args.runs = Math.max(1, Math.min(5, parseInt(v, 10) || 3));
  else if (k === 'out') args.out = v;
  else if (k === 'source' && ['auto', 'psi', 'lighthouse'].includes(v)) args.source = v;
  else if (k === 'status') args.status = true;
  else usage();
}
if (!args.status && !args.urls.length && !args.files.length) usage();

function usage() {
  console.error('usage: psi-report.mjs --url=<url> [--strategy=mobile|desktop|both] [--runs=3] [--out=dir] [--source=auto|psi|lighthouse]\n'
    + '       psi-report.mjs --file=<lighthouse.json> ... | --status');
  process.exit(2);
}

// Optional API key: env var first, then the private file written by set-psi-key.sh.
const KEY_FILE = path.join(process.env.XDG_CONFIG_HOME || path.join(os.homedir(), '.config'), 'sage-wp-toolkit', 'psi-api-key');
function apiKey() {
  if (process.env.PSI_API_KEY) return { key: process.env.PSI_API_KEY.trim(), from: 'PSI_API_KEY env var' };
  try {
    const key = fs.readFileSync(KEY_FILE, 'utf8').trim();
    if (key) return { key, from: 'saved key' };
  } catch { /* no saved key — that's fine */ }
  return null;
}
const mask = (k) => `${k.slice(0, 4)}…${k.slice(-4)}`;

function lighthouseInstalled() {
  const r = spawnSync('lighthouse', ['--version'], { encoding: 'utf8', shell: process.platform === 'win32' });
  return r.status === 0 ? r.stdout.trim() : null;
}

// Lighthouse metric audits shown as metrics, not as opportunities.
const METRIC_IDS = new Set(['first-contentful-paint', 'largest-contentful-paint', 'total-blocking-time',
  'cumulative-layout-shift', 'speed-index', 'interactive', 'max-potential-fid']);

const metricsOf = (lhr) => ({
  score: Math.round((lhr.categories?.performance?.score ?? NaN) * 100),
  FCP: lhr.audits['first-contentful-paint']?.numericValue,
  LCP: lhr.audits['largest-contentful-paint']?.numericValue,
  TBT: lhr.audits['total-blocking-time']?.numericValue,
  CLS: lhr.audits['cumulative-layout-shift']?.numericValue,
  SI: lhr.audits['speed-index']?.numericValue,
  TTFB: lhr.audits['server-response-time']?.numericValue ?? findNumber(lhr.audits['document-latency-insight'], /serverResponseTime|ttfb/i),
});

// Depth-first search for the first numeric value whose key matches `re` (insight audits vary between Lighthouse versions).
function findNumber(obj, re, depth = 0) {
  if (!obj || typeof obj !== 'object' || depth > 6) return undefined;
  for (const [k, v] of Object.entries(obj)) {
    if (re.test(k) && typeof v === 'number') return v;
    const found = findNumber(v, re, depth + 1);
    if (found !== undefined) return found;
  }
  return undefined;
}

// Collect DOM nodes ({selector, snippet}) anywhere inside an audit's details.
function nodesIn(obj, out = [], depth = 0) {
  if (!obj || typeof obj !== 'object' || depth > 8 || out.length >= 3) return out;
  if (obj.type === 'node' && (obj.snippet || obj.selector)) out.push(obj);
  for (const v of Object.values(obj)) nodesIn(v, out, depth + 1);
  return out;
}

// LCP breakdown rows ({label|subpart|phase, duration|timing}).
function phasesIn(obj, out = [], depth = 0) {
  if (!obj || typeof obj !== 'object' || depth > 8) return out;
  const label = obj.label ?? obj.subpart ?? obj.phase;
  const ms = obj.duration ?? obj.timing;
  if (typeof label === 'string' && typeof ms === 'number') out.push(`${label}: ${Math.round(ms)} ms`);
  for (const v of Object.values(obj)) phasesIn(v, out, depth + 1);
  return out;
}

function itemLabel(it) {
  const pick = it?.url ?? it?.source?.url ?? it?.node?.snippet ?? it?.node?.selector ?? it?.snippet ?? it?.selector
    ?? (typeof it?.entity === 'string' ? it.entity : it?.entity?.text) ?? it?.label;
  return typeof pick === 'string' ? pick.slice(0, 140) : null;
}

function opportunities(lhr) {
  const refs = new Set((lhr.categories?.performance?.auditRefs ?? []).map((r) => r.id));
  const out = [];
  for (const [id, a] of Object.entries(lhr.audits)) {
    if ((refs.size && !refs.has(id)) || METRIC_IDS.has(id)) continue;
    if (['notApplicable', 'manual', 'error'].includes(a.scoreDisplayMode)) continue;
    if (a.score !== null && a.score >= 0.9) continue;
    const s = a.metricSavings ?? {};
    // Rank by impact on the score: Lighthouse weights TBT 30 %, LCP 25 %, FCP 10 % (CLS 25 % is ranked separately).
    // Older audits only give overallSavingsMs — counted like LCP time.
    const ms = 0.25 * (s.LCP ?? 0) + 0.10 * (s.FCP ?? 0) + 0.30 * (s.TBT ?? 0) + 0.25 * (a.details?.overallSavingsMs ?? 0);
    const cls = s.CLS ?? 0;
    const bytes = a.details?.overallSavingsBytes ?? 0;
    if (!ms && !cls && !bytes && a.score === null) continue; // purely informative, nothing to save
    const items = (a.details?.items ?? []).map(itemLabel).filter(Boolean).slice(0, 3);
    out.push({ id, title: a.title, display: a.displayValue ?? '', s, ms, cls, bytes, items });
  }
  return out.sort((x, y) => (y.ms - x.ms) || (y.cls - x.cls) || (y.bytes - x.bytes));
}

function thirdParties(lhr) {
  const a = lhr.audits['third-parties-insight'] ?? lhr.audits['third-party-summary'];
  return (a?.details?.items ?? [])
    .map((it) => ({ name: itemLabel(it) ?? '?', main: it.mainThreadTime ?? 0, kb: Math.round((it.transferSize ?? 0) / 1024) }))
    .sort((x, y) => y.main - x.main).slice(0, 8);
}

const median = (nums) => {
  const v = nums.filter((n) => typeof n === 'number' && !Number.isNaN(n)).sort((a, b) => a - b);
  return v.length ? v[Math.floor((v.length - 1) / 2)] : undefined;
};
const fmt = (k, v) => v === undefined ? 'n/a' : k === 'score' ? String(v) : k === 'CLS' ? v.toFixed(3) : `${Math.round(v)} ms`;

function report(title, lhrs, field) {
  const ms = lhrs.map(metricsOf);
  const keys = ['score', 'FCP', 'LCP', 'TBT', 'CLS', 'SI', 'TTFB'];
  const med = Object.fromEntries(keys.map((k) => [k, median(ms.map((m) => m[k]))]));
  // Show details from the run whose score is the median one.
  const order = ms.map((m, i) => [m.score, i]).sort((a, b) => a[0] - b[0]);
  const lhr = lhrs[order[Math.floor((order.length - 1) / 2)][1]];

  console.log(`\n=== ${title}  (${lhrs.length} run${lhrs.length > 1 ? 's' : ''}, median)`);
  console.log(`  runs: ${ms.map((m) => m.score).join(' / ')}`);
  console.log('  ' + keys.map((k) => `${k} ${fmt(k, med[k])}`).join(' · '));

  const lcpAudits = Object.entries(lhr.audits).filter(([id]) => /lcp|largest-contentful-paint-element/.test(id));
  const node = lcpAudits.flatMap(([, a]) => nodesIn(a.details))[0];
  if (node) console.log(`  LCP element: ${node.selector ?? ''}\n    ${String(node.snippet ?? '').slice(0, 200)}`);
  const phases = [...new Set(lcpAudits.flatMap(([, a]) => phasesIn(a.details)))].slice(0, 6);
  if (phases.length) console.log(`  LCP breakdown: ${phases.join(' · ')}`);

  if (field) console.log(`  Real users (28 days, p75): ${field}`);

  console.log('  Opportunities (biggest estimated score impact first):');
  const ops = opportunities(lhr);
  if (!ops.length) console.log('    none above threshold');
  ops.slice(0, 15).forEach((o, i) => {
    const sav = [o.s.LCP && `LCP -${Math.round(o.s.LCP)}ms`, o.s.FCP && `FCP -${Math.round(o.s.FCP)}ms`,
      o.s.TBT && `TBT -${Math.round(o.s.TBT)}ms`, o.cls && `CLS -${o.cls.toFixed(3)}`,
      o.bytes && `-${Math.round(o.bytes / 1024)} KB`].filter(Boolean).join(', ');
    console.log(`    ${i + 1}. [${o.id}] ${o.title}${o.display ? ` — ${o.display}` : ''}${sav ? `  (${sav})` : ''}`);
    o.items.forEach((it) => console.log(`         · ${it}`));
  });

  const tp = thirdParties(lhr);
  if (tp.length) {
    console.log('  Third parties (main-thread time):');
    tp.forEach((t) => console.log(`    ${t.name} — ${Math.round(t.main)} ms, ${t.kb} KB`));
  }
}

function fieldSummary(body) {
  const m = body?.loadingExperience?.metrics;
  if (!m || body.loadingExperience.origin_fallback) return null;
  const p = (k) => m[k]?.percentile;
  return [`LCP ${p('LARGEST_CONTENTFUL_PAINT_MS') ?? 'n/a'} ms`, `INP ${p('INTERACTION_TO_NEXT_PAINT') ?? 'n/a'} ms`,
    `CLS ${p('CUMULATIVE_LAYOUT_SHIFT_SCORE') !== undefined ? (p('CUMULATIVE_LAYOUT_SHIFT_SCORE') / 100).toFixed(2) : 'n/a'}`,
    `TTFB ${p('EXPERIMENTAL_TIME_TO_FIRST_BYTE') ?? 'n/a'} ms`, `overall: ${body.loadingExperience.overall_category ?? 'n/a'}`].join(' · ');
}

class QuotaError extends Error {}

async function runPsi(url, strategy) {
  const q = new URLSearchParams({ url, strategy, category: 'performance' });
  const k = apiKey();
  const headers = k ? { 'X-Goog-Api-Key': k.key } : {}; // header, so the key never appears in a URL or log
  for (let attempt = 1; attempt <= 2; attempt++) {
    try {
      const res = await fetch(`https://www.googleapis.com/pagespeedonline/v5/runPagespeed?${q}`, { headers, signal: AbortSignal.timeout(180000) });
      const body = await res.json().catch(() => ({}));
      const msg = body?.error?.message ?? `HTTP ${res.status}`;
      if (res.status === 429 || /quota/i.test(msg)) throw new QuotaError(msg);
      if (!res.ok) throw new Error(msg);
      return body;
    } catch (e) {
      if (e instanceof QuotaError || attempt === 2) throw e; // quota: never retry
      await new Promise((r) => setTimeout(r, 10000)); // one retry for network hiccups — no loops
    }
  }
}

function runLighthouse(url, strategy) {
  const flags = [url, '--only-categories=performance', '--output=json', '--output-path=stdout', '--quiet',
    '--chrome-flags=--headless=new', ...(strategy === 'desktop' ? ['--preset=desktop'] : [])];
  const r = spawnSync('lighthouse', flags, { encoding: 'utf8', maxBuffer: 256 * 1024 * 1024, timeout: 240000, shell: process.platform === 'win32' });
  if (r.status !== 0) throw new Error((r.stderr || r.error?.message || 'lighthouse failed').trim().split('\n').pop());
  return { lighthouseResult: JSON.parse(r.stdout) };
}

const slug = (u) => u.replace(/^https?:\/\//, '').replace(/[^a-z0-9]+/gi, '-').replace(/^-|-$/g, '').slice(0, 60) || 'page';
const strategies = args.strategy === 'both' ? ['mobile', 'desktop'] : [args.strategy];

// ---- --status: what can measure right now (never prints the key) ----
if (args.status) {
  const k = apiKey();
  const lh = lighthouseInstalled();
  console.log(`PageSpeed API: ${k ? `own key (${mask(k.key)}, from ${k.from})` : 'no key — uses the free shared quota (fine; may run out)'}`);
  console.log(`Lighthouse on this computer: ${lh ? `installed (${lh}) — automatic fallback ready` : 'not installed — fallback would be pagespeed.web.dev by hand'}`);
  process.exit(0);
}

if (args.files.length) {
  const lhrs = args.files.map((f) => JSON.parse(fs.readFileSync(f, 'utf8'))).map((j) => j.lighthouseResult ?? j);
  report(`Lighthouse files: ${args.files.map((f) => path.basename(f)).join(', ')}`, lhrs, null);
}

// Measure every url × strategy with ONE source, so before/after numbers are comparable.
async function measureAll(source) {
  const results = [];
  for (const url of args.urls) {
    for (const strategy of strategies) {
      const lhrs = [];
      let field = null;
      for (let i = 1; i <= args.runs; i++) {
        try {
          const body = source === 'psi' ? await runPsi(url, strategy) : runLighthouse(url, strategy);
          lhrs.push(body.lighthouseResult);
          field ??= fieldSummary(body);
          if (args.out) fs.writeFileSync(path.join(args.out, `${slug(url)}-${strategy}-${source}-${i}.json`), JSON.stringify(body.lighthouseResult));
        } catch (e) {
          if (e instanceof QuotaError) throw e;
          console.error(`  ! ${source} ${strategy} run ${i} for ${url} failed: ${e.message}`);
        }
      }
      results.push({ url, strategy, lhrs, field });
    }
  }
  return results;
}

if (args.urls.length) {
  if (args.out) fs.mkdirSync(args.out, { recursive: true });
  let source = args.source === 'lighthouse' ? 'lighthouse' : 'psi';
  if (source === 'lighthouse' && !lighthouseInstalled()) {
    console.error('Lighthouse is not installed on this computer. Ask the user before installing it (npm install -g lighthouse).');
    process.exit(1);
  }
  let results;
  try {
    results = await measureAll(source);
  } catch (e) {
    if (!(e instanceof QuotaError)) throw e;
    const k = apiKey();
    console.error(`  ! PageSpeed API quota used up${k ? ' for your key' : ' (the free shared quota — not your fault)'}.`);
    if (args.source === 'auto' && lighthouseInstalled()) {
      console.error('  → Switching to Lighthouse on this computer for this whole measurement (same engine; compare it only with Lighthouse runs).');
      source = 'lighthouse';
      results = await measureAll(source);
    } else {
      console.error('    Ways to continue (pick one, then keep using it for before/after):\n'
        + '    1. Lighthouse on this computer: npm install -g lighthouse (ask the user first), then --source=lighthouse\n'
        + '    2. The user runs https://pagespeed.web.dev and shares the scores + top items (a screenshot is fine)\n'
        + `    3. Optional: save a free API key once — bash "${path.join(path.dirname(fileURLToPath(import.meta.url)), 'set-psi-key.sh')}"`);
      process.exit(1);
    }
  }
  const k = apiKey();
  console.log(`\nSource: ${source === 'psi' ? `PageSpeed API (${k ? 'own key' : 'free shared quota'})` : 'Lighthouse on this computer'}`
    + `  — use --source=${source} for the after-measurement so the numbers compare.`);
  for (const r of results) if (r.lhrs.length) report(`${r.url} — ${r.strategy}`, r.lhrs, r.field);
  if (results.every((r) => !r.lhrs.length)) process.exit(1);
}
process.exit(0);
