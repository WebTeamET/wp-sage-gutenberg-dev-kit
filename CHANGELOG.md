# Changelog

All notable changes to the `wp-sage-gutenberg-dev-kit` plugin. Versions match `plugins/wp-sage-gutenberg-dev-kit/.claude-plugin/plugin.json`.

## 2.0.0 — 2026-12-02

**Renamed to `wp-sage-gutenberg-dev-kit`** (plugin, marketplace and repo `WebTeamET/wp-sage-gutenberg-dev-kit`), so it
can't clash with older Sage toolkits still installed on teammates' machines. Commands now start with
`/wp-sage-gutenberg-dev-kit:`. **Everyone reinstalls once:** remove the old toolkit (README → Install), then install the
new one. Nothing else changes in how blocks, security or speed work.

New: evidence-based speed optimization, built from what worked on real Sage / Radicle speed projects.

- **New command `/wp-sage-gutenberg-dev-kit:speed-optimize`.** Asks the project's workflow first (where to measure, how code
  reaches live, how to release, whether third-party scripts may wait for the first interaction), then measures live,
  reads the PageSpeed/Lighthouse report, fixes only what the report proves, verifies nothing changed, and reports.
  `audit` argument = measure and report only.
- **New skill `speed-optimization`.** Rules for any speed work: evidence only (no guessing), live server response time
  first, a fixed order of work (server → LCP → render-blocking → third parties → JS/CSS → image attributes → CLS →
  backend → image files last), Sage structure kept, and anti-loop limits (state file, max 2 attempts per fix, stop rules).
  References: proven fix patterns with code, and measuring/verification/release steps.
- **Three read-only scripts:** `psi-report.mjs` (PageSpeed median of 3 + ranked report evidence; reads local Lighthouse
  JSON too; no API key needed, falls back to local Lighthouse or pagespeed.web.dev when the free quota is used up),
  `measure-server.sh` (live TTFB + cache/cookie/compression headers), `speed-scan.sh` (theme code hints).
- **New skill `pagespeed-key`** (optional). Say "add my PageSpeed key" (or `/wp-sage-gutenberg-dev-kit:pagespeed-key`): Claude opens
  Google Cloud, gives 3 short steps, then reads the copied key from the clipboard, checks it with Google, saves it to a
  private file outside every project and never shows it. "remove my PageSpeed key" deletes it. Without a key
  everything still works; when the free shared quota runs out, measuring switches to local Lighthouse automatically
  (if installed) or asks one simple question.
- **Zero tokens unless asked:** speed rules are not in the startup hook or the `CLAUDE.md` template; the speed skill
  loads only on an explicit speed / PageSpeed task; `/speed-optimize` runs only when typed (`disable-model-invocation`).
  The user's own specific instructions are done as given.
- **New SessionEnd hook:** `/logout` deletes the saved PageSpeed key, so the next person adds their own. Silent, no network.
- READMEs point to the new command and skills.
- **Docs:** `README.md` is now a short install guide (2 commands inside Claude Code). All detail moved to the new
  `DOCUMENTATION.md`, linked from the README.

## 1.3.0 — 2026-12-01

Rules now switch on by themselves on every teammate's PC, instead of waiting for Claude to pick the right skill.

- **New startup hook** (`plugins/sage-wp-toolkit/hooks/`). When a session starts in a Sage / Acorn project, it loads the core
  rules: editor parity, security hardening, the supply-chain scan command (with the real path), front-end rules,
  ACF safety and no credentials. It replaces the personal `~/.claude/rules/sage/` rule file that only one machine had.
  It is read-only, uses no network, takes ~300 tokens and only runs in Sage projects; other projects get nothing.
- **ACF safety rules** added to `wordpress-sage-theme/references/acf.md`, with a pointer in the skill. Covered: never
  import a whole field-group JSON over a live DB, save_json without load_json, keep field keys stable and hook by name,
  guard `get_field()`, empty `post__in` returns everything, lock script fields to `unfiltered_html`, fast relationship
  pickers, and apply field changes per environment.
- **`templates/CLAUDE.md.template`** now lists every mandatory skill, not only the front-end rules.
- README: new "Startup rules (automatic)" section and a troubleshooting row.

## 1.2.1 — 2026-12-01

Makes the repo installable and usable on any teammate's machine.

- **Fixed:** `wp-block-development` and `wp-performance` called their helper scripts with relative paths (`node skills/...`). Those paths break once the plugin is installed, because Claude runs from the theme folder. Both now use `${CLAUDE_PLUGIN_ROOT}`.
- **Fixed:** `wp-block-development` told Claude to run `wp-project-triage/scripts/detect_wp_project.mjs`, a skill that is not in this plugin. That step is replaced with a simple project-type check. `wp-interactivity-api` is now marked as optional and not included.
- **README:** GitHub Desktop is now the main install path, since terminal git rejects passwords on private repos. Added Windows paths, a requirements table, "check it works" steps, prerequisites per command, update steps, troubleshooting and uninstall.
- **Added `.gitattributes`** so that Windows checkouts keep LF line endings. With CRLF, the bash scan script fails and the checksums don't match.

## 1.2.0 — 2026-12-01

The first release from this repository (`WebTeamET/wordpress-sage-toolkit`). It merges the self-maintained local edition (1.1.0-local) back into a shared, versioned repo.

- **Marketplace renamed** from `sage-wp-toolkit-local` to `wordpress-sage-toolkit` so that it matches the repo. The plugin name (`sage-wp-toolkit`) and every slash command stay the same. If you used the local edition, see *Moving from the local edition* in `README.md`.
- **README rewritten**: install, per-project setup, commands, security scan, updating, releasing.
- `wordpress-sage-theme` skill: replaced a client project name in the examples with `my-theme`, and removed an invalid `wp scaffold theme-theme` command (a Sage theme is created with `composer create-project roots/sage`).
- `plugin.json`: added `homepage` and `repository`, and dropped "Local edition" from the description.
- `LOCAL-EDITION.md` replaced by this changelog. `SHA256SUMS.txt` regenerated.
- `.gitignore` now covers zips, `.env` files and `.claude/settings.local.json`.
- Before this import, both source archives were scanned for PolinRider / supply-chain markers. Nothing was found, and every file matched its SHA-256 manifest.

## 1.1.0-local — 2026-10-28

A local, self-maintained edition based on `crea8ivedev/sage-gutenberg-block-wp-toolkit` @ `2d78965` (plugin v1.0.2).

| Change | Where |
|---|---|
| **New skill: editor parity** (mandatory). The editor looks like the frontend (`apiVersion: 3`, the same tags and classes as Blade, theme CSS loaded in the editor iframe). All text is inline `RichText`, images are click-to-replace, links sit in the block toolbar, the sidebar holds settings only, and repeaters are `InnerBlocks`. | `plugins/sage-wp-toolkit/skills/gutenberg-editor-parity/SKILL.md` |
| **New skill: security hardening** (mandatory). Part A: nothing unauthenticated can write or inject (AJAX, REST `permission_callback`, admin actions, script fields limited to `unfiltered_html`, block attribute sanitizing). Part B: PolinRider supply-chain defence. | `plugins/sage-wp-toolkit/skills/security-hardening/SKILL.md` |
| **Read-only PolinRider scanner.** Checks build configs for hidden or obfuscated payloads, and also checks install-time scripts, forced git updates and detached `node` processes. Exit `0` = clean, `1` = stop. | `plugins/sage-wp-toolkit/skills/security-hardening/scripts/supply-chain-scan.sh` |
| `make-acorn-block` and `figma-to-block` rewritten to match. Text is RichText on the canvas instead of a sidebar `TextControl`, links sit in the toolbar, the sidebar holds settings only, and repeaters are `InnerBlocks`. Sanitizing happens in the PHP class, and `{!! !!}` is used only on `wp_kses_post` values. The supply-chain scan runs before every build, and an editor-parity done check runs at the end. | `plugins/sage-wp-toolkit/commands/` |
| `add-branding-section` checklist: no `nopriv` save handlers; script fields are only for `unfiltered_html` users. | `plugins/sage-wp-toolkit/commands/add-branding-section.md` |

## 1.0.2 and earlier

Original shared toolkit (`crea8ivedev/sage-gutenberg-block-wp-toolkit`): front-end code rules, Sage/Blade/ACF patterns, Gutenberg block development, WP performance diagnostics, bundled Figma MCP, and the three scaffolding commands.
