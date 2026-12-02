# Measure, verify, release

`$S` = `${CLAUDE_PLUGIN_ROOT}/skills/speed-optimization/scripts`.

## 1. Measuring

| What | Command | Notes |
|---|---|---|
| Live server | `bash "$S/measure-server.sh" <url> 5` | Warm median TTFB, one cache-busted request, cache/cookie/compression headers (cookie values hidden). Always works, no key. |
| What can measure now | `node "$S/psi-report.mjs" --status` | Saved key? (masked) Lighthouse installed? Never prints the key. |
| Live score + evidence — **source A** | `node "$S/psi-report.mjs" --url=<url> --strategy=both --runs=3 --out=<state-dir>/psi` | PageSpeed API, **no key needed**. Median of 3, LCP element, LCP breakdown, opportunities ranked by impact, third parties, real-user field data. Uses a saved key automatically (`/sage-wp-toolkit:pagespeed-key`, or env `PSI_API_KEY`), sent in a header. The no-key quota is shared worldwide; when it's used up the script switches to source B if Lighthouse is installed, else stops (no retry loop). |
| **Source B** — Lighthouse from this computer, against the **live** URL | `node "$S/psi-report.mjs" --url=<url> --source=lighthouse ...` (needs `lighthouse` installed — ask before `npm install -g lighthouse`) | Same engine as PageSpeed, 3 runs for a median. Scores differ a few points from PageSpeed (different machine/network) — compare B with B, never B with A. Saved Lighthouse JSON can be read with `--file=`. |
| **Source C** — the user runs pagespeed.web.dev | Ask: "Please run pagespeed.web.dev on <url> and share the mobile + desktop scores and the top items (screenshot is fine)." | The number the client sees. Use for the final before/after; it can't be automated. |
| Best-possible ("ceiling") | Same Lighthouse command + `--blocked-url-patterns=*third-party-domain*` per third party | Shows what the code alone can reach; explains any gap to the target. |
| Code scan | `bash "$S/speed-scan.sh" <theme-dir>` | Read-only hints; each hint still needs report evidence before it becomes a fix. |

**Rules**
- Same URLs, same strategy, median of 3, before and after. PSI scores swing ±5 between runs — that's why.
- Change counts only if ≥ 3 score points or ≥ 10 % on the targeted metric.
- Field data (real users, 28 days) does not move right after a release; judge releases on lab data, mention field data.
- **Local false alarms** (ignore locally): cache lifetimes, HTTP/2, text compression, document latency — local Apache/Nginx
  dev setups don't do them; check them on live only. A `public/hot` file means Vite dev mode — local numbers are invalid.
- Never measure a URL that requires login.

## 2. Proving nothing changed

Record **before** any edit (step 1 of the command), compare **after** each release group:

1. **Markup diff** — save the rendered HTML of each key page before/after (`curl -s <url> > before/<page>.html`). Allowed
   differences: added attributes (`loading`, `decoding`, `fetchpriority`, `srcset`, `sizes`), added preload/`<link>`s,
   removed duplicate/dequeued assets, changed asset hashes. Any changed tag, class or text → stop and explain.
2. **Screenshots** — desktop 1440 px and phone 390 px, full page, of each key page. Use what the project already has
   (Playwright in Radicle, headless Chrome, a browser MCP). Without a browser tool, list the pages for the user to check.
   Compare after letting lazy content load (scroll to bottom first).
3. **Console + network** — no new JS errors; each script/style loads once; delayed third parties still fire after a scroll.
4. **Click-through** — every slider, tab, accordion/FAQ, popup, menu (desktop + mobile), form, search, cart/checkout step
   that exists on the changed pages.
5. **Server side** — `php -l` on changed PHP files, no new lines in `debug.log`, `npm run build` passes,
   `wp acorn view:clear` (or `optimize:clear`) after Blade changes.
6. **Admin** — open the block editor / ACF screens of a changed page type; no console errors.

A failed check → revert that change first, then investigate (max 2 attempts, see the skill's anti-loop rules).

## 3. Releasing — follow the workflow the user chose in step 0

- **FTP / single-file upload:** give an ordered list — 1) new built files in `public/build/assets/`, 2) `public/build/manifest.json`
  **last of the build**, 3) PHP/Blade files, 4) clear the host/page cache. Never delete old hashed build files on live
  (cached HTML may still reference them). Note that `vite.config.js` and `resources/` sources are not read on live.
  Merge any file the client edited on live before uploading over it.
- **Git / CI deploy:** the user commits and pushes — suggest a commit message only (`perf(scope): …`), never commit.
- **Someone else uploads:** hand over the file list + a one-paragraph change note.
- After each release: clear cache, re-run `psi-report.mjs` on the affected pages only.

## 4. Final report template

```
Speed — <site>, <date>
Target: mobile 95 / desktop 98      Workflow: <choice from step 0>

| Page | Mobile before → after | Desktop before → after | LCP | TBT | CLS | TTFB (live) |

Shipped (each: report evidence → change → measured effect)
Blocked / not done (each: evidence → why → who can fix it: client / host / plugin vendor)
Ceiling (third parties blocked): <score> — gap to target is caused by: <items>
Files changed / upload list
Suggested commit message
```
