---
name: speed-optimization
description: 'Sage/Radicle PageSpeed optimization playbook. Use ONLY when the user explicitly asks for a speed / PageSpeed optimization task on a site or page (e.g. "optimize PageSpeed of the whole site", "use the toolkit to make this site faster") or runs /wp-sage-gutenberg-dev-kit:speed-optimize. Not for small edits the user dictates — do those exactly as asked.'
---

# Speed Optimization — Sage / Radicle

Senior-engineer playbook distilled from real Sage/Radicle speed projects (one went mobile 57 → 93, desktop 66 → 98).

**When this applies (no wasted tokens):**
- The user asked for a speed / PageSpeed optimization *task* (whole site, a page, a score target), or named this
  toolkit for it → for a full run, Read `${CLAUDE_PLUGIN_ROOT}/commands/speed-optimize.md` and follow it step by step;
  for a narrower ask, apply these rules to that scope.
- The user gave their own specific instruction (e.g. "add lazy loading to this image", "defer this script") → do exactly
  that, nothing more. Don't start an audit, don't load the references.

## 1. The three laws

1. **Evidence, never theory.** Every fix starts from a line in the PageSpeed / Lighthouse report (audit id + its
   estimated savings) or a command's output. No report item → no fix. Words like "probably", "likely", "should help"
   are not allowed in a fix decision — measure it, or ask the user.
2. **Same look, same behaviour.** Layout, design, content and every feature stay identical — proven by the checks in
   `references/measure-and-verify.md`, never assumed. If a fix can't be proven safe, it is not shipped.
3. **Live is the judge.** Scores and server response time are measured on the live (or staging) URL. Local numbers are
   only for catching regressions — local servers answer in ~50 ms while live servers can take 1 s or more.

## 2. Order of work (follow the report, biggest savings first, within this order)

| # | Area | Why this order |
|---|---|---|
| 1 | **Server response / page cache** (TTFB, `document-latency-insight`, `server-response-time`) | Everything waits on the HTML. If live TTFB > 600 ms, nothing else fixes it. Often a plugin setting, not code. |
| 2 | **LCP discovery + priority** (`lcp-discovery-insight`, `lcp-breakdown-insight`, `prioritize-lcp-image`) | Preload + `fetchpriority="high"` on the proven LCP element. |
| 3 | **Render-blocking CSS / fonts** (`render-blocking-insight`, `font-display-insight`) | Self-host fonts, unused global CSS off, plugin CSS only where used. |
| 4 | **Third-party main-thread work** (`third-parties-insight`, TBT) | Start on first interaction, with a measured minimal fallback delay. |
| 5 | **Unused / duplicated / legacy JS, then CSS** | Import only what is used; load heavy libraries only on pages that need them. |
| 6 | **Image attributes in code** (`image-delivery-insight`, lazy, sizes) | `loading`, `decoding`, right-size `src`/`srcset` from sizes WordPress already made. |
| 7 | **Layout shift** (CLS) | `width`/`height`, `aspect-ratio`, reserved space. |
| 8 | **Backend** (slow queries, autoload, object cache) | Use the `wp-performance` skill. |
| 9 | **Replacing image files — LAST OPTION** | Re-encoding / re-uploading / new crops only after every code fix, only with user approval, delivered as a list for the client. |

## 3. Hard rules

- **Keep the Sage structure.** Keep every existing tag, class and Blade partial. Only *add* attributes, WordPress
  filters/actions or config flags. Never swap theme `<img>` tags for `wp_get_attachment_image()`, never add a custom
  image-helper layer, never rewrite a template to "the WordPress way".
- **No logic in Blade.** Decisions (which page needs which asset) go in `app/filters.php` or a service provider, not
  in `@php(...)` inside templates.
- **Fix the source, not the output.** Change `vite.config.js`, `theme.json` generator flags, enqueue code — never a
  built file in `public/build/`.
- **Never lazy-load, delay or shrink the hero / first-screen image**, and never suggest it.
- **Off unless the user approves:** critical-CSS splitting, moving jQuery, host image-CDN resizing/cropping,
  re-encoding the hero, changing font loading in a way that shows a visible font swap, delaying anything a visitor
  sees (signup popup, chat bubble), delaying consent / payment / cart / booking scripts (never delay those at all).
- **Ask before** any plugin setting change, server/hosting change, tracking delay (client consent) or package install.
- **No credentials** in code or chat. A PageSpeed API key is optional; it is saved only through
  the `pagespeed-key` skill (clipboard → private file outside every project) or the `PSI_API_KEY` env var.
  Never ask for it in chat, never read or print the key file.

## 4. Anti-loop rules (never burn hours on one thing)

- Write the goal, baseline and plan to the state file (see the command) and **re-read it before every step.**
- **Max 2 attempts per fix.** Still no measurable gain, or any regression → revert it, mark it `blocked: <evidence>`,
  move on. A 3rd attempt needs the user's OK.
- **Noise rule:** a change counts only if the median of 3 runs moves by ≥ 3 score points or ≥ 10 % on the targeted
  metric. Don't chase smaller moves.
- **Stop and report** when: the target is reached; or 3 releases in a row gain nothing; or every remaining report item
  is outside the code (third-party, hosting, content) — say exactly which item and who can fix it.
- Never re-audit the whole site after every edit. Re-measure only the pages the change touches.

## 5. Timing is calibrated to the live server — minimum delay only

Delays are measured, never copied. Full method in `references/fixes.md` § Timing.
- Third-party fallback timer starts at the `load` event (it already scales with server speed), begins at 1.5 s and
  steps to 3 s → 5 s **only** while the report still shows that script in TBT / main-thread work. Max 5 s.
- First-party code never waits on a timer — use `defer` / `type="module"` / dynamic `import()` / `requestIdleCallback`.

## References

- `references/fixes.md` — proven fix patterns with code, in the order above, plus the timing method.
- `references/measure-and-verify.md` — measuring (PSI, Lighthouse, server), proving nothing changed, releasing.
- Scripts (read-only): `scripts/psi-report.mjs`, `scripts/measure-server.sh`, `scripts/speed-scan.sh`;
  `scripts/set-psi-key.sh` saves the optional key (run it only through the `pagespeed-key` skill).
