---
description: Make a Sage / Radicle WordPress site as fast as possible (target PageSpeed 95 mobile / 98 desktop) with zero layout or functionality change — evidence from PageSpeed/Lighthouse only, live server timing, no loops
argument-hint: "[live-url] [audit]"
---

# Speed Optimize

Work like a senior WordPress performance engineer with 15+ years of experience: measure first, fix what the report
proves, change as little as possible, prove nothing broke, and stop when the evidence runs out.

Arguments: `$ARGUMENTS` — an optional live URL, and the word `audit` for **measure-and-report only (no code changes)**.
A request phrased as "status", "info" or "check" also means audit only.

**Load the `sage-wp-toolkit:speed-optimization` skill first.** Its rules (evidence only, same look and behaviour,
order of work, anti-loop, timing) apply to every step below. Fix code patterns: its `references/fixes.md`.
Measuring and verification: its `references/measure-and-verify.md`.
Scripts: `S="${CLAUDE_PLUGIN_ROOT}/skills/speed-optimization/scripts"`.

**Goal:** mobile ≥ 95 and desktop ≥ 98 on PageSpeed Insights (median of 3) for the agreed pages, with the site looking
and working exactly as before. If the evidence shows the goal can't be reached in code (third parties, hosting,
content), reach the best possible score and say exactly what blocks the rest and who can fix it.

---

## Anti-loop protocol (read before starting, re-read before every step)

1. **State file** — create `~/.claude/speed-optimize/<project-folder-name>/state.md` (outside the repo, so it is never
   committed) and keep it current:
   ```
   GOAL: mobile 95 / desktop 98 on <pages>, no visual/functional change
   WORKFLOW: <answers from step 0>
   PROTECTED: <things the user said not to touch>
   BASELINE: <page: mobile/desktop/LCP/TBT/CLS/live TTFB>
   PLAN: <numbered fixes, each with its report evidence>  status: todo | done (+effect) | blocked (evidence) | reverted
   CURRENT STEP: <step number + fix number>
   ATTEMPTS: <fix #: n/2>
   ```
   On resume (new session), read this file first and continue from CURRENT STEP — never restart the audit.
2. **Re-read the state file** at the start of every step and before every fix. If what you are doing is not on the
   PLAN, stop and get back to it.
3. **Max 2 attempts per fix**, then revert + mark `blocked` with the evidence + move on. A 3rd attempt needs the user's OK.
4. **No guessing.** Every cause you state cites a measurement (report audit id + number, or command output). If you
   can't measure it, ask the user — don't theorise.
5. **Stop and report** when: goal reached · 3 releases in a row gained nothing beyond noise · every remaining report
   item is outside the code · the user's budget/time is reached. Never keep "trying one more thing" silently.
6. **Checkpoint every 5 fixes**: a 3-line status to the user (done / score now / next).

---

## Step 0 — Agree the workflow (ask once, short, with recommendations)

Detect first, don't ask what you can read:
- Stack: Sage (theme folder with `composer.json` requiring `roots/acorn`) or Radicle (repo root with `public/content`
  or `bedrock/`). Note the build command, whether `public/hot` exists (dev mode) and whether Playwright is set up.
- Live URL: from `$ARGUMENTS`, the project `CLAUDE.md`, or `WP_HOME` — else ask.
- Key pages: home + one URL of each main template (page, post, archive, product, landing) from the menu/sitemap.

Then ask with the AskUserQuestion tool — one call, plain words, recommended option first:

1. **"Where should I measure speed?"** — *Live site (Recommended: Google scores the live site)* · Staging copy · Local only (scores won't match Google).
2. **"How do code changes reach the live site?"** — *FTP / file upload* · Git push / deploy pipeline · Someone else uploads · Not going live yet.
3. **"How should we release the fixes?"** — *One group at a time, re-test live after each (Recommended)* · All together after full local testing · One fix at a time (slowest, safest).
4. **"Can tracking, chat and popup scripts start on the visitor's first scroll or tap instead of page load?"** — *Yes, I'll confirm with the client (Recommended: usually the biggest mobile gain)* · No, keep them as they are · Ask me for each script.

Also ask in one line (free text): "Anything I must not touch? (e.g. the home hero)". Write all answers to the state file.

Check the measuring tools silently: `node "$S/psi-report.mjs" --status` (never prints the key). **Don't ask about an API
key up front** — measuring works without one. Never ask the user to paste a key into the chat.
Run the supply-chain scan before any `npm`/`composer` command: `bash "${CLAUDE_PLUGIN_ROOT}/skills/security-hardening/scripts/supply-chain-scan.sh" <theme>` — exit 1 = stop.

## Step 1 — Measure (no changes)

1. **Live server first** — for each key page: `bash "$S/measure-server.sh" <url> 5`. Record warm median TTFB, the
   cache-busted TTFB, cache HIT/MISS, session cookies, compression. TTFB > 600 ms → server/cache is fix #1.
2. **PageSpeed (no API key needed)** — `node "$S/psi-report.mjs" --url=<page> [--url=...] --strategy=both --runs=3 --out=<state-dir>/psi/before`.
   Record median score, FCP, LCP, TBT, CLS, the **LCP element** and **LCP breakdown**, real-user field data.
   The script picks the source itself: PageSpeed API (own key if saved, else the free shared quota); if that quota is
   used up and Lighthouse is installed, it switches to Lighthouse for the whole measurement. It prints `Source: …` —
   write it in the state file and pass the same `--source=` for every later measurement so numbers compare.
   Only if it stops (quota used up, no Lighthouse), ask once with AskUserQuestion — **"Google's free PageSpeed limit is
   used up for now. How should we continue?"**:
   - *Add my free API key (Recommended — 1 minute: copy the key, then type `/sage-wp-toolkit:pagespeed-key`)*
   - Install Lighthouse on this computer (`npm install -g lighthouse`, one time)
   - I'll run pagespeed.web.dev myself and share the scores (a screenshot is fine)
   Then continue with that choice. Don't retry the API in a loop.
3. **Ceiling** (if `lighthouse` is installed): run once with each third-party origin blocked
   (`--blocked-url-patterns`). This is the best the code can reach; the gap to it is the third parties' cost.
4. **Before snapshots** for verification: rendered HTML of each key page, full-page screenshots at 1440 px and 390 px,
   console errors, the list of scripts/styles loaded. See `measure-and-verify.md` § 2.

## Step 2 — Read the report (evidence table)

From the median runs, build one table, sorted by the report's estimated savings:
`# | page/strategy | audit id | what the report says (numbers, files) | area (skill § 2 order)`.
Only report items go in. The order of work follows the skill's § 2 table; inside an area, biggest savings first.
**Image file replacement always goes last**, whatever its savings.

## Step 3 — Find the code behind each item

1. `bash "$S/speed-scan.sh" <theme-dir>` for hints.
2. For every evidence row: find the exact file and line that causes it (template, enqueue, plugin, config). Read the
   code — never assume. A hint with no report evidence is ignored.
3. Note for each: smallest possible change, risk, how it will be proven safe.

**Audit mode stops here** → give the evidence table, the causes, the proposed fixes and the expected effect. No edits.

## Step 4 — Fix plan for approval

Show the plan as a short numbered list: `fix — evidence (audit + number) — one-line before/after — expected effect — risk`.
Flag anything needing consent (third-party delay, plugin setting, hosting change, image re-uploads).
Write it to the state file as PLAN. **Wait for the user's OK.**

## Step 5 — Fix (one group at a time, per the agreed workflow)

For each fix in PLAN order:
1. Re-read the state file. Confirm the evidence is still in the latest report.
2. Make the smallest change (patterns in `references/fixes.md`). Keep tags, classes, structure. Comment the non-obvious WHY.
3. Verify locally right away: `php -l`, build passes, the markup diff shows only allowed changes, the feature still works.
4. Update the state file (done / attempts).

At the end of each release group (or each fix, if the user chose "one at a time"):
- Run the full verification (`measure-and-verify.md` § 2) on the affected pages.
- Release per the workflow from step 0 (`measure-and-verify.md` § 3) — give the upload list, or the commit message to
  suggest. Never commit or push yourself.
- After the user confirms it is live: clear cache, re-measure the affected pages (median of 3). Record the effect.
  No gain beyond noise → attempt 2 or revert, per the anti-loop rules.

Timing values (third-party fallback, deferred images) are set from the live measurements, minimum first —
`references/fixes.md` § Timing.

## Step 6 — Final verification

Full § 2 checks on every key page against the step 1 snapshots, desktop and phone. Any difference → fix or revert
before reporting.

## Step 7 — Report

Use the template in `measure-and-verify.md` § 4: before/after table, every shipped fix with its evidence and measured
effect, blocked items with who can fix them, the ceiling result, files changed / upload list, and a suggested commit
message (`perf(scope): …`). Update the state file to `DONE`.
