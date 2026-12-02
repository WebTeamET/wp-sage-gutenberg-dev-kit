# WordPress Sage Toolkit — Full Documentation

Everything about the `sage-wp-toolkit` Claude Code plugin in one place.
New here? The short install guide is in [`README.md`](README.md). Come back to this file when you need detail.

**Current version: 1.3.0** · Changes: [`CHANGELOG.md`](CHANGELOG.md)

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

### 1.2 Slash commands — you run these

| Command | Use it to | Needs |
|---|---|---|
| `/sage-wp-toolkit:make-acorn-block` | Build a dynamic Gutenberg block (PHP class + Blade view + JSX editor + CSS) from HTML you paste. | A Sage / Acorn theme |
| `/sage-wp-toolkit:figma-to-block` | Build a block from a Figma URL, then check it against a screenshot. | Figma connected (see [3.4](#34-connect-figma-only-for-figma-to-block)) |
| `/sage-wp-toolkit:add-branding-section` | Add a settings section to the **Appearance → Branding** admin page (all 5 layers). | A theme that already has `app/Providers/BrandingServiceProvider.php` |

How to use each one: [section 5](#5-how-to-use-it).

### 1.3 Startup rules — automatic

When Claude Code starts inside a **Sage / Acorn project** (a `composer.json` that requires `roots/acorn`, in the project
root or a normal theme folder), a startup hook loads the core rules into the session: editor parity, security, the
supply-chain scan, front-end rules and ACF safety. You don't type anything.

- In any other project it prints nothing and costs nothing.
- It is read-only: it only looks for `composer.json` files, uses no network and runs no project code.
- To check it: start Claude Code in a Sage project and ask *"which sage-wp-toolkit rules are active?"*

### 1.4 Bundled Figma connection

The plugin includes Figma's official MCP server (`https://mcp.figma.com/mcp`). Each person signs in with their own
Figma account. No tokens are shared or stored in this repo.

---

## 2. Requirements

| What | Why |
|---|---|
| [Claude Code](https://claude.com/claude-code), recent version (`claude --version`) | Runs the plugin |
| Access to `WebTeamET/wordpress-sage-toolkit` on GitHub | The repo is private, so ask a WebTeamET admin to add your GitHub account |
| [GitHub Desktop](https://desktop.github.com) | Only if the quick 2-command install fails with `Authentication failed` |
| Node.js 20+ | Only for the two helper scripts (block list, performance report) |
| `bash` | Runs the security scan. Built into macOS and Linux; on Windows use **Git Bash** (comes with Git for Windows) or WSL |
| PHP 8.2+ and Composer | For the theme projects you work on, not for the plugin itself |

---

## 3. Installation — detailed

### 3.1 Quick install — 2 commands in Claude Code

Open Claude Code (any folder) and run:

```
/plugin marketplace add WebTeamET/wordpress-sage-toolkit
```

```
/plugin install sage-wp-toolkit@wordpress-sage-toolkit
```

1. The first command adds this repo as a plugin source (a "marketplace").
2. The second command installs the toolkit — all skills, commands, the startup hook and the Figma connection.
3. Restart Claude Code. Done — it now works in every project on your computer.

Because the repo is private, your computer must already be signed in to GitHub (GitHub CLI `gh auth login`, an SSH key,
or a saved git credential). A normal GitHub password is **rejected**. If you see `Authentication failed`, use 3.2.

### 3.2 Install with GitHub Desktop (if the 2 commands fail)

1. Open GitHub Desktop and sign in: **Settings → Accounts → Sign in to GitHub.com** (Windows: **File → Options → Accounts**).
2. **File → Clone Repository… → GitHub.com** tab → select `WebTeamET/wordpress-sage-toolkit`.
3. **Local path:** choose a permanent folder, for example `~/Documents/wordpress-sage-toolkit`
   (Windows: `C:\Users\<you>\Documents\wordpress-sage-toolkit`). Click **Clone**.
4. In Claude Code, run the same 2 commands, but with the folder path instead of the GitHub name:

   ```
   /plugin marketplace add ~/Documents/wordpress-sage-toolkit
   ```

   ```
   /plugin install sage-wp-toolkit@wordpress-sage-toolkit
   ```

   Windows: use the full path, e.g. `C:\Users\<you>\Documents\wordpress-sage-toolkit`.

Keep this folder; don't move or delete it. Claude Code reads the plugin from it, and you update by pulling into it.

Prefer the terminal? The same commands work outside Claude Code:
`claude plugin marketplace add "<path or WebTeamET/wordpress-sage-toolkit>"` then
`claude plugin install sage-wp-toolkit@wordpress-sage-toolkit --scope user`.

### 3.3 Check it works

1. Restart Claude Code.
2. Type `/sage-wp-toolkit:` — the three commands should appear.
3. Optional: run `/plugin` (or `claude plugin list` in a terminal) and check `sage-wp-toolkit` shows **Version 1.3.0**, **enabled**.

### 3.4 Connect Figma (only for `figma-to-block`)

In Claude Code run `/mcp`, choose **figma** and sign in with your Figma account. You only do this once.

### 3.5 Moving from an older edition

If you had the older `sage-wp-toolkit-local` folder edition or the original `sage-gutenberg-block-wp-toolkit`, remove it
**before** installing so the two copies don't clash. Run in a terminal and ignore any "not found" messages:

```bash
claude plugin uninstall sage-wp-toolkit@sage-wp-toolkit-local --scope user
claude plugin marketplace remove sage-wp-toolkit-local
claude plugin uninstall sage-wp-toolkit@sage-gutenberg-block-wp-toolkit --scope user
claude plugin marketplace remove sage-gutenberg-block-wp-toolkit
```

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
/sage-wp-toolkit:make-acorn-block hero-section
```

1. Give a block name in kebab-case (e.g. `hero-section`). If you leave it out, Claude asks.
2. Paste the full HTML for the section.
3. Optional: add notes after `Notes:` — e.g. *"Notes: the button links to the contact page; cards are repeatable"*.

Claude creates the PHP class, Blade view, JSX editor and CSS, runs the security scan before building, and finishes
with the editor-parity check (build passes, block inserts without "invalid content" warnings).

### 5.3 Build a block from Figma — `figma-to-block`

```
/sage-wp-toolkit:figma-to-block hero-section
```

1. Connect Figma first ([3.4](#34-connect-figma-only-for-figma-to-block)). Without it, the command stops with *"Figma is not connected"*.
2. Give the block name and a Figma link to a frame, section or component
   (right-click the frame in Figma → **Copy link to selection**).
3. Claude reads the design, builds the block and compares it to a Figma screenshot.

### 5.4 Add a Branding settings section — `add-branding-section`

```
/sage-wp-toolkit:add-branding-section Add a Contact Info section with phone, email and address
```

Describe the section and its fields. Claude picks field names and types and adds all 5 layers: provider, getter,
AJAX save, admin UI and defaults. The theme must already have `app/Providers/BrandingServiceProvider.php`.

### 5.5 Helper scripts (Claude runs these for you)

| Script | What it does | Needs |
|---|---|---|
| `skills/wp-block-development/scripts/list_blocks.mjs` | Lists the blocks in a project | Node.js 20+ |
| `skills/wp-performance/scripts/perf_inspect.mjs --path=<wp-path> [--url=<url>]` | Backend performance report | Node.js 20+ and WP-CLI |
| `skills/security-hardening/scripts/supply-chain-scan.sh [dir]` | Supply-chain scan — see [section 6](#6-security-scan-polinrider--supply-chain) | `bash` |

(Paths are inside `plugins/sage-wp-toolkit/` in your cloned folder.)

---

## 6. Security scan (PolinRider / supply chain)

Run this **before** `npm install`, `npm ci`, `npm run dev|build` or `composer install` whenever you pull, clone or unzip code.
It is read-only: it changes nothing, makes no network calls and runs no project code.

```bash
bash "$HOME/Documents/wordpress-sage-toolkit/plugins/sage-wp-toolkit/skills/security-hardening/scripts/supply-chain-scan.sh" /path/to/theme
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

When someone pushes a new version:

1. Only if you installed with GitHub Desktop (3.2): select `wordpress-sage-toolkit` → **Fetch origin** → **Pull origin**.
2. In Claude Code run `/plugin marketplace update wordpress-sage-toolkit`
3. Restart Claude Code. `/plugin` shows the new version number.

---

## 8. Troubleshooting

| Problem | Fix |
|---|---|
| `Authentication failed` / `Password authentication is not supported` | Your computer's git isn't signed in to GitHub. Use the GitHub Desktop install ([3.2](#32-install-with-github-desktop-if-the-2-commands-fail)). |
| Repo isn't listed in GitHub Desktop's clone window | Your GitHub account doesn't have access yet. Ask a WebTeamET admin. |
| `/sage-wp-toolkit:` commands don't appear | Restart Claude Code. Then check `claude plugin list` shows the plugin as **enabled**; if it is disabled, run `claude plugin enable sage-wp-toolkit@wordpress-sage-toolkit`. |
| Two copies of the plugin / odd behaviour | An older edition is still installed. See [3.5](#35-moving-from-an-older-edition). |
| `figma-to-block` says Figma is not connected | Run `/mcp` → **figma** → sign in. |
| `bash: command not found` on Windows | Run the scan from **Git Bash** or WSL instead of PowerShell or CMD. |
| `node: command not found` | Install Node.js 20+ (LTS) from nodejs.org. Only the block-list and performance helpers need it. |
| Startup rules don't appear in a Sage project | Start Claude Code from the project folder (or its parent), and check that the theme's `composer.json` requires `roots/acorn`. On Windows, Claude Code needs Git Bash installed to run hooks. |
| Plugin stopped working after moving the cloned folder | Run `claude plugin marketplace remove wordpress-sage-toolkit`, then repeat [3.2](#32-install-with-github-desktop-if-the-2-commands-fail) with the new path. |

---

## 9. Uninstall

```bash
claude plugin uninstall sage-wp-toolkit@wordpress-sage-toolkit --scope user
claude plugin marketplace remove wordpress-sage-toolkit
```

Then delete the cloned folder if you no longer need it.

---

## 10. For maintainers

### 10.1 Making changes

1. Edit the files in your cloned folder: skills are `plugins/sage-wp-toolkit/skills/<name>/SKILL.md` and commands are
   `plugins/sage-wp-toolkit/commands/<name>.md`. Restart Claude Code to try the changes; the plugin is read from this folder.
2. When a skill runs a bundled script, write the path as `${CLAUDE_PLUGIN_ROOT}/skills/<name>/scripts/<file>`, never a
   relative path. Relative paths break once the plugin is installed.
3. Bump `version` in `plugins/sage-wp-toolkit/.claude-plugin/plugin.json` and add an entry to `CHANGELOG.md`.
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
wordpress-sage-toolkit/
├── .claude-plugin/marketplace.json      # marketplace catalogue (name: wordpress-sage-toolkit)
├── plugins/
│   └── sage-wp-toolkit/
│       ├── .claude-plugin/plugin.json   # plugin manifest + version
│       ├── .mcp.json                    # bundled Figma MCP server
│       ├── commands/                    # /sage-wp-toolkit:* slash commands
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
