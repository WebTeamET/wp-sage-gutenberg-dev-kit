# WP Sage Gutenberg Dev Kit — Full Documentation

Everything about the `wp-sage-gutenberg-dev-kit` Claude Code plugin in one place.
New here? The 3-minute visual setup guide is [`README.md`](README.md). Come back to this file when you need detail.

**Current version: 2.0.0** · Changes: [`CHANGELOG.md`](CHANGELOG.md)

## Contents

1. [What the toolkit does](#1-what-the-toolkit-does)
2. [Requirements](#2-requirements)
3. [Installation — detailed](#3-installation--detailed)
4. [Set up a theme project](#4-set-up-a-theme-project)
5. [How to use it](#5-how-to-use-it)
6. [Security scan (PolinRider / supply chain)](#6-security-scan-polinrider--supply-chain)
7. [Getting updates](#7-getting-updates)
8. [Troubleshooting](#8-troubleshooting)
9. [Uninstall](#9-uninstall)
10. [For maintainers](#10-for-maintainers)
11. [Repository structure](#11-repository-structure)

---

## 1. What the toolkit does

A Claude Code plugin from Encircle Technologies for **Sage 11 WordPress themes** (Blade + Tailwind v4 + Vite + Acorn).
Once installed, Claude follows the same rules on every Sage project:

- Gutenberg blocks look and edit exactly like the frontend.
- PHP is secure by default (no unauthenticated writes, no injected code).
- A supply-chain scan runs before anything gets installed or built.

It has four parts:

### 1.1 Skills — automatic

Claude loads these by itself when the task matches. You never call them by name.

| Skill | What it does |
|---|---|
| `gutenberg-editor-parity` | **Mandatory for every block.** The editor canvas looks exactly like the frontend. Text is edited inline with `RichText`, images are click-to-replace, links sit in the block toolbar, the sidebar holds settings only, and repeaters are `InnerBlocks`. |
| `security-hardening` | **Mandatory.** (A) Nothing unauthenticated can write data or inject code: AJAX, REST, forms, script fields and block attributes are all covered. (B) PolinRider supply-chain defence: a read-only scan must pass before any `npm` / `composer` / build command. |
| `frontend-code-rules` | HTML/CSS/JS conventions: design tokens, breakpoints, markup structure, accessibility and performance. Applies to every front-end edit. |
| `wordpress-sage-theme` | Sage, Blade and ACF patterns, theme scaffolding, the template hierarchy and ACF safety rules. |
| `wp-block-development` | Gutenberg internals: `block.json`, attributes, deprecations, inner blocks, dynamic rendering. |
| `wp-performance` | Backend diagnostics: autoloaded options, cron, DB queries, object cache, WP-CLI profiling. |
| `pagespeed-key` | *Optional.* Say "add / remove my PageSpeed key" — guided setup in under a minute, saved privately, never shown. |
| `speed-optimization` | **Loads only when you ask for a speed / PageSpeed task** (zero tokens otherwise; your own one-line instructions are done as you say). Fixes only what the PageSpeed / Lighthouse report proves, measures the live server first, keeps layout and features identical, and never loops on one fix (max 2 attempts, then stop and report). |

### 1.2 Slash commands — you run these

| Command | Use it to | Needs |
|---|---|---|
| `/wp-sage-gutenberg-dev-kit:make-acorn-block` | Build a dynamic Gutenberg block (PHP class + Blade view + JSX editor + CSS) from HTML you paste. | A Sage / Acorn theme |
| `/wp-sage-gutenberg-dev-kit:figma-to-block` | Build a block from a Figma URL, then check it against a screenshot. | Figma connected (see [3.4](#34-connect-figma-only-for-figma-to-block)) |
| `/wp-sage-gutenberg-dev-kit:add-branding-section` | Add a settings section to the **Appearance → Branding** admin page (all 5 layers). | A theme that already has `app/Providers/BrandingServiceProvider.php` |
| `/wp-sage-gutenberg-dev-kit:speed-optimize` | Make a site as fast as possible (target PageSpeed 95 mobile / 98 desktop) with no change to layout or features. | Node.js 20+ (no API key needed) |

How to use each one: [section 5](#5-how-to-use-it).

### 1.3 Startup rules — automatic

When Claude Code starts inside a **Sage / Acorn project** (a `composer.json` that requires `roots/acorn`, in the project
root or a normal theme folder), a startup hook loads the core rules into the session: editor parity, security, the
supply-chain scan, front-end rules and ACF safety. You don't type anything. (Speed rules are **not** loaded here — they
load only when you ask for speed work, so they cost nothing otherwise.)

- In any other project it prints nothing and costs nothing.
- It is read-only: it only looks for `composer.json` files, uses no network and runs no project code.
- To check it: start Claude Code in a Sage project and ask *"which wp-sage-gutenberg-dev-kit rules are active?"*

### 1.4 Bundled Figma connection

The plugin includes Figma's official MCP server (`https://mcp.figma.com/mcp`). Each person signs in with their own
Figma account. No tokens are shared or stored in this repo.

---

## 2. Requirements

| What | Why |
|---|---|
| [Claude Code](https://claude.com/claude-code), recent version (`claude --version`) | Runs the plugin |
| Access to `WebTeamET/wp-sage-gutenberg-dev-kit` on GitHub | The repo is private: ask a WebTeamET admin to add your GitHub account (Read is enough) |
| A one-time GitHub sign-in on your computer: [GitHub CLI](https://cli.github.com) → `gh auth login` + `gh auth setup-git` | Lets install and auto-update download the private repo. Or skip it and use GitHub Desktop (3.2) |
| Node.js 20+ | For the helper scripts (block list, performance report, PageSpeed report) |
| `bash` | Runs the security scan. Built into macOS and Linux; on Windows use **Git Bash** (comes with Git for Windows) or WSL |
| PHP 8.2+ and Composer | For the theme projects you work on, not for the plugin itself |

---

## 3. Installation — detailed

### 3.1 Quick install — 2 commands in Claude Code

Open Claude Code (any folder) and run:

```
/plugin marketplace add https://github.com/WebTeamET/wp-sage-gutenberg-dev-kit.git
```

```
/plugin install wp-sage-gutenberg-dev-kit@wp-sage-gutenberg-dev-kit
```

1. The first command adds this repo as a plugin source (a "marketplace").
2. The second command installs the toolkit — all skills, commands, the startup hook and the Figma connection.
3. Restart Claude Code. Done — it now works in every project on your computer.

The repo is private, so your computer must be signed in to GitHub once — easiest: `gh auth login` then `gh auth setup-git`
(GitHub CLI). A normal GitHub password is **rejected**. `Authentication failed` / `Repository not found`? Sign in, or use 3.2.

### 3.2 Install from a folder (no sign-in needed: GitHub Desktop)

1. In GitHub Desktop, sign in (**Settings → Accounts**; Windows: **File → Options → Accounts**), then **File → Clone
   Repository → GitHub.com** → `WebTeamET/wp-sage-gutenberg-dev-kit` → a permanent folder, e.g.
   `~/Documents/wp-sage-gutenberg-dev-kit` (Windows: `C:\Users\<you>\Documents\wp-sage-gutenberg-dev-kit`) → **Clone**.
   (Also fine for testing local changes: any folder with the code, e.g. a ZIP from **Code → Download ZIP**.)
2. In Claude Code, run the same 2 commands, but with the folder path instead of the GitHub name:

   ```
   /plugin marketplace add ~/Documents/wp-sage-gutenberg-dev-kit
   ```

   ```
   /plugin install wp-sage-gutenberg-dev-kit@wp-sage-gutenberg-dev-kit
   ```

   Windows: use the full path, e.g. `C:\Users\<you>\Documents\wp-sage-gutenberg-dev-kit`.

Keep this folder; don't move or delete it. Claude Code reads the plugin from it; update by pulling into it (a ZIP has to be downloaded again).

Prefer the terminal? The same commands work outside Claude Code:
`claude plugin marketplace add "<path or WebTeamET/wp-sage-gutenberg-dev-kit>"` then
`claude plugin install wp-sage-gutenberg-dev-kit@wp-sage-gutenberg-dev-kit --scope user`.

### 3.3 Check it works

1. Restart Claude Code.
2. Type `/wp-sage-gutenberg-dev-kit:` — the toolkit's commands should appear.
3. Optional: run `/plugin` (or `claude plugin list` in a terminal) and check `wp-sage-gutenberg-dev-kit` shows **Version 2.0.0**, **enabled**.

### 3.4 Connect Figma (only for `figma-to-block`)

In Claude Code run `/mcp`, choose **figma** and sign in with your Figma account. You only do this once.

### 3.5 Moving from an older edition

This toolkit used to be called `sage-wp-toolkit` (marketplaces `wordpress-sage-toolkit`, `sage-wp-toolkit-local`), and
before that `sage-gutenberg-block-wp-toolkit`. If any of those is installed, remove it **before** installing, or both
load at once and their rules clash. Run in a terminal and ignore any "not found" messages:

```bash
claude plugin uninstall sage-wp-toolkit@wordpress-sage-toolkit --scope user
claude plugin marketplace remove wordpress-sage-toolkit
claude plugin uninstall sage-wp-toolkit@sage-wp-toolkit-local --scope user
claude plugin marketplace remove sage-wp-toolkit-local
claude plugin uninstall sage-wp-toolkit@sage-gutenberg-block-wp-toolkit --scope user
claude plugin marketplace remove sage-gutenberg-block-wp-toolkit
```

Then restart Claude Code and install as in 3.1. Your commands now start with `/wp-sage-gutenberg-dev-kit:`.

---

## 4. Set up a theme project

Do this once per Sage theme project. Plugins can't load project-wide notes on their own, so each project gets a `CLAUDE.md`:

1. Copy `templates/CLAUDE.md.template` from your cloned folder into the theme project's root and rename it to `CLAUDE.md`.
2. Fill in the placeholders: `<CLIENT_NAME>`, `<FIGMA_FILE_URL>`, `<THEME_FOLDER>`, `<TEXT_DOMAIN>`, `<BLOCK_NAMESPACE>`
   (and `<OPTION_PREFIX>` if the theme uses the Branding page).
3. Keep credentials out of it. Write `[API_KEY]`-style placeholders and never paste real tokens or passwords.

---

## 5. How to use it

Always start Claude Code **from the theme project folder** (or its parent) so the startup rules switch on.

### 5.1 Everyday work — just ask

For normal tasks you don't need a command. Ask in plain words and the right skill loads by itself:

- *"Add a hover state to the card component"* → front-end rules
- *"Create a REST endpoint that saves the newsletter form"* → security hardening
- *"Why is the homepage slow?"* → performance diagnostics
- *"Add an ACF field group for team members"* → Sage/ACF patterns + ACF safety rules

### 5.2 Build a block from HTML — `make-acorn-block`

```
/wp-sage-gutenberg-dev-kit:make-acorn-block hero-section
```

1. Give a block name in kebab-case (e.g. `hero-section`). If you leave it out, Claude asks.
2. Paste the full HTML for the section.
3. Optional: add notes after `Notes:` — e.g. *"Notes: the button links to the contact page; cards are repeatable"*.

Claude creates the PHP class, Blade view, JSX editor and CSS, runs the security scan before building, and finishes
with the editor-parity check (build passes, block inserts without "invalid content" warnings).

### 5.3 Build a block from Figma — `figma-to-block`

```
/wp-sage-gutenberg-dev-kit:figma-to-block hero-section
```

1. Connect Figma first ([3.4](#34-connect-figma-only-for-figma-to-block)). Without it, the command stops with *"Figma is not connected"*.
2. Give the block name and a Figma link to a frame, section or component
   (right-click the frame in Figma → **Copy link to selection**).
3. Claude reads the design, builds the block and compares it to a Figma screenshot.

### 5.4 Add a Branding settings section — `add-branding-section`

```
/wp-sage-gutenberg-dev-kit:add-branding-section Add a Contact Info section with phone, email and address
```

Describe the section and its fields. Claude picks field names and types and adds all 5 layers: provider, getter,
AJAX save, admin UI and defaults. The theme must already have `app/Providers/BrandingServiceProvider.php`.

### 5.5 Speed up a site — `speed-optimize`

```
/wp-sage-gutenberg-dev-kit:speed-optimize https://example.com
```

Add `audit` at the end to only measure and report, with no code changes.

**When it runs:** only when you type the command, or clearly ask for a speed task — e.g. *"optimize PageSpeed of the
whole site"* or *"use the toolkit to make this page faster"*. Your own specific instructions (e.g. *"add lazy loading to
this image"*) are done exactly as you say, without the playbook. Nothing speed-related loads otherwise — zero tokens.

**No API key needed.** Scores come from Google's PageSpeed API (free, no key). That free limit is shared by everyone,
so sometimes it's used up. Then the command switches by itself to Lighthouse on your computer (if installed), or asks
you one question: add a key, install Lighthouse, or run [pagespeed.web.dev](https://pagespeed.web.dev) yourself.
It always compares before/after from the same source.

**Want your own limit? (optional)** Say **"add my PageSpeed key"** — see [5.6](#56-pagespeed-api-key-optional).

What happens:

1. **4 quick questions** (each with a recommended answer): where to measure (live recommended), how code reaches the
   live site (FTP / Git / someone else), how to release (one group at a time recommended), and whether tracking/chat/popup
   scripts may wait for the visitor's first scroll or tap. Plus: "anything I must not touch?"
2. **Measure** — live server response time and cache, PageSpeed mobile + desktop (median of 3), the largest element (LCP),
   and before-screenshots.
3. **Read the report** — every fix must come from a line in the PageSpeed / Lighthouse report. No guessing.
4. **Plan** — a short list (evidence → change → expected gain → risk) for you to approve.
5. **Fix** in this order: server/cache → main image → render-blocking CSS/fonts → third-party scripts → JS/CSS size →
   image attributes → layout shift → backend → replacing image files (last, only with your OK).
6. **Prove nothing changed** — markup diff, screenshots, every slider/tab/popup/form clicked, build passes.
7. **Report** — before/after scores, what shipped, what's blocked and who can fix it, the upload list, a commit message.

Built-in safety: progress is saved in `~/.claude/speed-optimize/<project>/state.md` (outside the repo) so a new session
continues where the last one stopped; each fix gets at most 2 attempts; it stops and reports instead of looping.
If 95 / 98 can't be reached in code (e.g. third-party scripts or hosting), the report says exactly what blocks it.

### 5.6 PageSpeed API key (optional)

Not needed — it only gives you your own daily PageSpeed limit. **Free, no credit card.**

| Say to Claude | What happens |
|---|---|
| **"add my PageSpeed key"** | Claude opens Google Cloud and gives 3 short steps (Enable → create API key → copy). Say "done" and it's checked and saved. |
| **"is my PageSpeed key saved?"** | Shows yes/no (masked, e.g. `AIza…1a2B`). |
| **"remove my PageSpeed key"** | Deletes it. |

Same as `/wp-sage-gutenberg-dev-kit:pagespeed-key` (with `status` or `remove`). The key is read from your clipboard, saved in a
private file only you can read (outside every project, never committed), and never shown in chat.
**Logging out of Claude Code (`/logout`) deletes the saved key automatically**, so the next person adds their own.
**Never paste a key into the chat** — if it happens, delete that key in Google Cloud and make a new one.

### 5.7 Helper scripts (Claude runs these for you)

| Script | What it does | Needs |
|---|---|---|
| `skills/wp-block-development/scripts/list_blocks.mjs` | Lists the blocks in a project | Node.js 20+ |
| `skills/wp-performance/scripts/perf_inspect.mjs --path=<wp-path> [--url=<url>]` | Backend performance report | Node.js 20+ and WP-CLI |
| `skills/security-hardening/scripts/supply-chain-scan.sh [dir]` | Supply-chain scan — see [section 6](#6-security-scan-polinrider--supply-chain) | `bash` |
| `skills/speed-optimization/scripts/psi-report.mjs --url=<url>` | PageSpeed median of 3 + the report's fixes ranked by savings | Node.js 20+ |
| `skills/speed-optimization/scripts/measure-server.sh <url>` | Live server response time + cache headers | `bash`, `curl` |
| `skills/speed-optimization/scripts/speed-scan.sh [theme]` | Theme code hints for speed problems | `bash` |
| `skills/speed-optimization/scripts/set-psi-key.sh [--status\|--remove]` | Saves the optional PageSpeed key safely | `bash`, `curl` |

(Paths are inside `plugins/wp-sage-gutenberg-dev-kit/` in your cloned folder.)

---

## 6. Security scan (PolinRider / supply chain)

Run this **before** `npm install`, `npm ci`, `npm run dev|build` or `composer install` whenever you pull, clone or unzip code.
It is read-only: it changes nothing, makes no network calls and runs no project code.

```bash
bash "$HOME/Documents/wp-sage-gutenberg-dev-kit/plugins/wp-sage-gutenberg-dev-kit/skills/security-hardening/scripts/supply-chain-scan.sh" /path/to/theme
```

| Exit code | Meaning |
|---|---|
| `0` | Clean — safe to install and build. |
| `1` | **Stop.** Review every flagged line before building anything. |
| `2` | Wrong usage (the folder doesn't exist). |

`make-acorn-block` and `figma-to-block` run this scan for you. When installing, prefer
`npm ci --ignore-scripts` and `composer install --no-scripts --no-plugins`, and never use `--force`.

---

## 7. Getting updates

**Turn on auto-update once:** `/plugin` → **Marketplaces** → **wp-sage-gutenberg-dev-kit** → enable **auto-update**
(it is off by default for team plugins). Then, at each start, Claude Code fetches the new version and shows
*"Plugin updated: wp-sage-gutenberg-dev-kit · Run /reload-plugins to apply"*.

Without auto-update, or for a folder install:

1. Folder install with GitHub Desktop: select the repo → **Fetch origin** → **Pull origin**.
2. In Claude Code run `/plugin marketplace update wp-sage-gutenberg-dev-kit`
3. Restart Claude Code (or `/reload-plugins`). `/plugin` shows the new version number.

Private repo: auto-update runs in the background with your saved GitHub sign-in (`gh auth setup-git`). Without it,
update manually as above.

---

## 8. Troubleshooting

| Problem | Fix |
|---|---|
| `Authentication failed` / `Repository not found` | Your computer isn't signed in to GitHub (`gh auth login` + `gh auth setup-git`), or your account has no access yet. Or use the GitHub Desktop install ([3.2](#32-install-from-a-folder-no-sign-in-needed-github-desktop)). |
| Repo isn't listed in GitHub Desktop's clone window | Your GitHub account doesn't have access yet. Ask a WebTeamET admin. |
| `/wp-sage-gutenberg-dev-kit:` commands don't appear | Restart Claude Code. Then check `claude plugin list` shows the plugin as **enabled**; if it is disabled, run `claude plugin enable wp-sage-gutenberg-dev-kit@wp-sage-gutenberg-dev-kit`. |
| Two copies of the plugin / odd behaviour | An older edition is still installed. See [3.5](#35-moving-from-an-older-edition). |
| `figma-to-block` says Figma is not connected | Run `/mcp` → **figma** → sign in. |
| `speed-optimize` says *Quota exceeded* | Normal — Google's free no-key limit is shared and sometimes used up. The command switches to Lighthouse or asks how to continue. Optional: say "add my PageSpeed key" ([5.6](#56-pagespeed-api-key-optional)). |
| `bash: command not found` on Windows | Run the scan from **Git Bash** or WSL instead of PowerShell or CMD. |
| `node: command not found` | Install Node.js 20+ (LTS) from nodejs.org. Only the block-list and performance helpers need it. |
| Startup rules don't appear in a Sage project | Start Claude Code from the project folder (or its parent), and check that the theme's `composer.json` requires `roots/acorn`. On Windows, Claude Code needs Git Bash installed to run hooks. |
| Plugin stopped working after moving the cloned folder | Run `claude plugin marketplace remove wp-sage-gutenberg-dev-kit`, then repeat [3.2](#32-install-from-a-folder-no-sign-in-needed-github-desktop) with the new path. |

---

## 9. Uninstall

```bash
claude plugin uninstall wp-sage-gutenberg-dev-kit@wp-sage-gutenberg-dev-kit --scope user
claude plugin marketplace remove wp-sage-gutenberg-dev-kit
```

Then delete the cloned folder if you no longer need it.

---

## 10. For maintainers

### 10.1 Making changes

1. Edit the files in your cloned folder: skills are `plugins/wp-sage-gutenberg-dev-kit/skills/<name>/SKILL.md` and commands are
   `plugins/wp-sage-gutenberg-dev-kit/commands/<name>.md`. Restart Claude Code to try the changes; the plugin is read from this folder.
2. When a skill runs a bundled script, write the path as `${CLAUDE_PLUGIN_ROOT}/skills/<name>/scripts/<file>`, never a
   relative path. Relative paths break once the plugin is installed.
3. Bump `version` in `plugins/wp-sage-gutenberg-dev-kit/.claude-plugin/plugin.json` and add an entry to `CHANGELOG.md`.
   **Always bump the version** — without a new version number, teammates' auto-update does not deliver the change.
   Update the version number in `README.md` and this file too.
4. Check the manifests: `claude plugin validate .` (one warning about `contributors` is expected and harmless).
5. Regenerate the checksum file from the repo root:

   ```bash
   find . -type f ! -path './.git/*' ! -name SHA256SUMS.txt ! -name .DS_Store | LC_ALL=C sort | xargs shasum -a 256 > SHA256SUMS.txt
   ```

6. In GitHub Desktop, write a summary such as `feat(skills): add …` or `fix(commands): …`, click **Commit to main**, then **Push origin**.

To check that a copy hasn't been tampered with (for example, a downloaded zip): `shasum -a 256 -c SHA256SUMS.txt`.

### 10.2 Adding another plugin later

Create `plugins/<name>/` with its own `.claude-plugin/plugin.json`, then add an entry to the `plugins` array in
`.claude-plugin/marketplace.json` with `"source": "./plugins/<name>"`.

### 10.3 Ground rules for this repo

- No credentials, tokens, `.env` files or `.claude/settings.local.json`. Use the Figma MCP sign-in, never a pasted token.
- No client names, client code or client data in examples. Use placeholders such as `my-theme` and `<CLIENT_NAME>`.
- No dependencies. The plugin is Markdown plus a few read-only scripts, and it should stay that way.

---

## 11. Repository structure

```
wp-sage-gutenberg-dev-kit/
├── .claude-plugin/marketplace.json      # marketplace catalogue (name: wp-sage-gutenberg-dev-kit)
├── plugins/
│   └── wp-sage-gutenberg-dev-kit/
│       ├── .claude-plugin/plugin.json   # plugin manifest + version
│       ├── .mcp.json                    # bundled Figma MCP server
│       ├── commands/                    # /wp-sage-gutenberg-dev-kit:* slash commands (incl. speed-optimize)
│       ├── hooks/                       # startup hook: loads core rules in Sage projects
│       └── skills/                      # auto-loaded skills (+ references, scripts)
├── templates/CLAUDE.md.template         # per-project CLAUDE.md starting point
├── .gitattributes                       # keeps LF line endings (scripts break with Windows CRLF)
├── CHANGELOG.md
├── DOCUMENTATION.md                     # this file
├── SHA256SUMS.txt                       # file checksums (regenerate on every change)
└── README.md                            # short install guide
```

## Contributors

- Encircle Technologies web team
- [Nimesh Gorfad](https://github.com/nimeshgorfad) (original toolkit)
