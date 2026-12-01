---
name: security-hardening
description: 'MANDATORY security rules for Sage / Acorn WordPress themes and plugins — (A) no unauthenticated or insecure request can write data or inject code/HTML (AJAX, REST, forms, admin actions, script fields, block attributes), and (B) PolinRider-style supply-chain defence before any npm/composer install, build, pull or deploy. Use whenever writing or reviewing PHP that handles requests or outputs data, any block PHP class/Blade view, and BEFORE running npm install / npm ci / npm run dev|build / composer install after pulling code. Apply automatically, do not wait to be asked.'
---

# Security Hardening — Sage / Acorn (MANDATORY)

Two threats, two parts:

- **Part A — Injection:** no unauthenticated or insecure request may write data, change settings, or get code/HTML
  into a page.
- **Part B — PolinRider supply chain:** malicious code hidden in build config files that runs on your machine or
  server the moment you run `npm run dev` / `build`.

When a rule cannot be met, stop and tell the user in one line — never ship around it silently.

---

## Part A — Nothing unauthenticated can write or inject

### A1. AJAX (`admin-ajax.php`)
- `wp_ajax_nopriv_{action}` (public) is for **read-only** public data only.
- Anything that **writes** (options, posts, meta, ACF fields, files, emails) needs **all** of:
  `wp_ajax_{action}` (logged in) + `check_ajax_referer()` + `current_user_can('<cap>')`.
- A public form that must write (contact, zip lookup that stores data, newsletter) needs: nonce +
  **server-side** captcha verification (real API call, never hard-coded `success`) + length limits + sanitizing +
  rate limiting. Never let a public request append to an option without limits.

### A2. REST API
- Every `register_rest_route()` has a `permission_callback`. It must **return `true`, `false` or `WP_Error`** —
  never a `WP_REST_Response` / array / object (those are truthy → route becomes public).
- `'__return_true'` only for data that is meant to be public **and** read-only.
- Write routes: `current_user_can()` in `permission_callback`; nonce (`X-WP-Nonce`) for cookie auth.
- Every `args` entry has `sanitize_callback` + `validate_callback`. Bulk exports (CSV, all locations, all users)
  are never public.

### A3. Admin actions, settings, options pages
- `admin_post_*` / settings saves → `current_user_can('manage_options')` (or narrower) + `check_admin_referer()`.
- No `admin_post_nopriv_*` handlers that write.

### A4. Script / raw-HTML fields (header/footer scripts, tracking codes, custom code blocks)
- Only users with `unfiltered_html` may **see or save** them:
  - ACF: `acf/prepare_field/name=<field>` → return `false` when `!current_user_can('unfiltered_html')`;
    `acf/update_value/name=<field>` (or `acf/pre_update_value`) → keep the old value for those users.
- Never store visitor input in a field that is later printed unescaped.

### A5. Blocks (PHP class + Blade view)
- Sanitize every attribute in the PHP class before `view()`:
  RichText → `wp_kses_post()` · URL → `esc_url_raw()` · ID/count → `absint()` · toggle → `(bool)` ·
  variant/select → whitelist with `in_array(..., true)` · plain text → `sanitize_text_field()` ·
  `className` → `sanitize_html_class()` per class.
- Blade: `{{ }}` everywhere. `{!! !!}` only for values already passed through `wp_kses_post()` or for
  `$innerHtml` assembled from escaped child views.
- No server-side `wp_remote_get()` of a URL taken from block attributes (SSRF).

### A6. General PHP
- Output escaping: `esc_html`, `esc_attr`, `esc_url`, `wp_kses_post` when echoing outside Blade.
- SQL: `$wpdb->prepare()` always; never interpolate request data.
- Never: `eval`, `create_function`, `assert($string)`, `preg_replace` with `/e`, `unserialize()` of request data
  (use JSON), `include`/`require` of a path built from request data, `base64_decode`/`gzinflate`/`str_rot13` feeding
  code execution, remote code fetch.
- File uploads: `wp_handle_upload()` with an explicit `mimes` whitelist; never write into the theme directory.

### A7. Leftovers — remove before commit
- Debug endpoints (`?test=`, `?debug=`, `var_dump`/`print_r` behind a query var), standalone PHP files in the
  theme that bootstrap WordPress (`require 'wp-load.php'`) and run without auth, one-off migration scripts.
- Anything web-reachable that runs without login is a vulnerability, even if "nobody knows the URL".

### A8. Site hardening defaults (recommend, don't silently change)
`DISALLOW_FILE_EDIT` (and `DISALLOW_FILE_MODS` on production), XML-RPC off if unused, restrict
`/wp-json/wp/v2/users` for anonymous users, admin usernames not equal to display names.

---

## Part B — PolinRider supply-chain defence

### What it is (seen on our own projects, Oct 2026)
- A commit **rewrites history** (force-push, same author + date as the clean commit) and appends **obfuscated
  JavaScript to a build config file** — e.g. the theme's `vite.config.js`. The payload is often pushed far to the
  right with whitespace so the file looks normal in an editor.
- It runs when Node **loads the config** (`npm run dev`, `npm run build`, deploy builds): `eval` of a decoded
  payload, looks up its C2 address through a **blockchain RPC**, then starts a **detached `node` process** that keeps
  beaconing to the attacker even after the build ends.
- Targets: `vite.config.*`, `tailwind.config.*`, `postcss.config.*`, `bud.config.*`, `webpack*.js`,
  `next.config.*`, `eslint` configs, `gulpfile.js`, any `*.config.{js,mjs,cjs,ts}`, `package.json` lifecycle
  scripts (`preinstall`, `install`, `postinstall`, `prepare`).

### B1. Before ANY npm/composer command after pulling, cloning, unzipping or switching branch
Run the read-only scan (this skill's script):

```bash
bash "${CLAUDE_PLUGIN_ROOT}/skills/security-hardening/scripts/supply-chain-scan.sh" <theme-or-repo-dir>
```

Exit `0` = clean → continue. Exit `1` = findings → **STOP**: do not run npm/composer/build, show the user each
finding, and wait. If the script path does not resolve, run the same checks by hand (sections 1–5 of the script).

### B2. Git hygiene
- After every `git pull`/`fetch`: a `(forced update)` on a shared branch = treat as compromised until the diff is
  reviewed. Check with `git reflog --date=iso | grep -i forced`.
- Review every change to config files and `package.json`:
  `git log -p --since="30 days ago" -- '*.config.*' package.json composer.json`.
- Recommend branch protection on GitHub (no force-push, no deletion) for `main`/`staging`/`production`.

### B3. Installing packages
- Only what is strictly needed, from the official registry, latest stable (or security LTS). Justify every new dep.
- `npm ci --ignore-scripts` from the committed lockfile (never `npm install` on a server). Then
  `npm audit signatures` and `npm audit`. Never `--force`.
- Prefer a cooling period for new versions: `npm install <pkg> --before=<date 7 days ago> --ignore-scripts`.
- No `npx -y <unknown-package>`, no `curl … | sh`, no packages from GitHub URLs / tarballs / mirrors.
- Composer: `composer install --no-scripts --no-plugins` (add `--no-dev` for production) + `composer audit`.

### B4. Running-process check (after a suspicious build, or on a server)
- `ps -axo pid,ppid,lstart,command | awk '$2==1 && /node/'` → a `node` whose parent is PID 1 and whose command
  is not your dev server = suspicious.
- `lsof -nP -i | grep -i node` → node connections to unknown IPs.
- If found: do not kill-and-forget. Tell the user, note PID / start time / remote IP / working directory, and treat
  every token on that machine as leaked (rotation is the user's call).

### B5. Deploys
- Deploy only a reviewed commit hash. Build from a scanned checkout. Never build on a server from a branch that saw
  a forced update until the diff is reviewed.

---

## Done check

- [ ] No write action reachable without login + nonce + capability (AJAX, REST, admin-post, forms)
- [ ] Every REST `permission_callback` returns bool / `WP_Error`
- [ ] Script/raw-HTML fields limited to `unfiltered_html` users
- [ ] Block PHP sanitizes every attribute; Blade escapes; `{!! !!}` only on kses'd values
- [ ] No eval / remote code / unprepared SQL / debug leftovers
- [ ] `supply-chain-scan.sh` exit 0 before any npm/composer/build command
