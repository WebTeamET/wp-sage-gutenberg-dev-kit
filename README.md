# WordPress Sage Toolkit

A Claude Code plugin from Encircle Technologies for **Sage 11 WordPress themes** (Blade + Tailwind v4 + Vite + Acorn).
Install it once and Claude follows the same rules on every Sage project: blocks that look and edit like the frontend,
secure PHP by default, and a supply-chain scan before anything gets built.

**Current version: 1.3.0.** See [`CHANGELOG.md`](CHANGELOG.md).

---

## What you get

### Skills (they load automatically when the task matches, so you never call them by name)

| Skill | What it does |
|---|---|
| `gutenberg-editor-parity` | **Mandatory for every block.** The editor canvas looks exactly like the frontend. Text is edited inline with `RichText`, images are click-to-replace, links sit in the block toolbar, the sidebar holds settings only, and repeaters are `InnerBlocks`. |
| `security-hardening` | **Mandatory.** (A) Nothing unauthenticated can write data or inject code: AJAX, REST, forms, script fields and block attributes are all covered. (B) PolinRider supply-chain defence: a read-only scan must pass before any `npm` / `composer` / build command. |
| `frontend-code-rules` | HTML/CSS/JS conventions: design tokens, breakpoints, markup structure, accessibility and performance. Applies to every front-end edit. |
| `wordpress-sage-theme` | Sage, Blade and ACF patterns, theme scaffolding and the template hierarchy. |
| `wp-block-development` | Gutenberg internals: `block.json`, attributes, deprecations, inner blocks, dynamic rendering. |
| `wp-performance` | Backend diagnostics: autoloaded options, cron, DB queries, object cache, WP-CLI profiling. |

### Slash commands (you run these yourself)

| Command | Use it to | Needs |
|---|---|---|
| `/sage-wp-toolkit:make-acorn-block` | Scaffold a dynamic Gutenberg block (PHP class + Blade view + JSX editor + CSS) from raw HTML and notes. | A Sage / Acorn theme |
| `/sage-wp-toolkit:figma-to-block` | Scaffold a block from a Figma URL, with screenshot verification. | Figma connected (see *After installing*) |
| `/sage-wp-toolkit:add-branding-section` | Add a settings section to the Appearance → Branding admin page (all 5 layers). | A theme that already has the Branding page (`app/Providers/BrandingServiceProvider.php`) |

### Startup rules (automatic)

When Claude Code starts inside a **Sage / Acorn project** (a `composer.json` that requires `roots/acorn`, in the project
root or a normal theme folder), the plugin's startup hook loads the core rules into the session: editor parity,
security, the supply-chain scan, front-end rules and ACF safety. You don't type anything, and the rules apply from the first message.

- In any other project it prints nothing and costs nothing.
- It is read-only: it only looks for `composer.json` files, uses no network and runs no project code.
- To check it: start Claude Code in a Sage project and ask *"which sage-wp-toolkit rules are active?"*

### Bundled Figma MCP

The plugin wires up Figma's official MCP server (`https://mcp.figma.com/mcp`). Each person signs in with their own
Figma account, and no tokens are shared or stored in this repo.

---

## Requirements

| What | Why |
|---|---|
| [Claude Code](https://claude.com/claude-code), recent version (`claude --version`) | Runs the plugin |
| Access to `WebTeamET/wordpress-sage-toolkit` on GitHub | The repo is private, so ask a WebTeamET admin to add your GitHub account |
| [GitHub Desktop](https://desktop.github.com) | The easiest way to download and update a private repo |
| Node.js 20+ | Only for the two helper scripts (block list, performance report) |
| `bash` | Runs the security scan. Built into macOS and Linux; on Windows use **Git Bash** (comes with Git for Windows) or WSL |
| PHP 8.2+ and Composer | For the theme projects you work on, not for the plugin itself |

---

## Installation (about 5 minutes)

### Step 1 — Download the repo with GitHub Desktop

1. Open GitHub Desktop and sign in: **Settings → Accounts → Sign in to GitHub.com** (Windows: **File → Options → Accounts**).
2. **File → Clone Repository… → GitHub.com** tab → select `WebTeamET/wordpress-sage-toolkit`.
3. **Local path:** choose a permanent folder, for example `~/Documents/wordpress-sage-toolkit` (Windows: `C:\Users\<you>\Documents\wordpress-sage-toolkit`).
4. Click **Clone**.

Keep this folder; don't move or delete it. Claude Code reads the plugin from it, and you update by pulling into it.

### Step 2 — Install the plugin

Open Terminal (Windows: PowerShell or Git Bash) and run the two commands below. Change the path if you cloned somewhere else, and keep the quotes.

```bash
claude plugin marketplace add "$HOME/Documents/wordpress-sage-toolkit"
claude plugin install sage-wp-toolkit@wordpress-sage-toolkit --scope user
```

On Windows PowerShell, use `"$env:USERPROFILE\Documents\wordpress-sage-toolkit"` as the path.

`--scope user` turns the plugin on for every project on your computer.

### Step 3 — Check it works

```bash
claude plugin list
```

You should see `sage-wp-toolkit@wordpress-sage-toolkit`, **Version: 1.3.0**, **Status: enabled**. Then:

1. Restart Claude Code.
2. Type `/sage-wp-toolkit:` in Claude Code, and the three commands should appear.
3. Run `/mcp`, choose **figma** and sign in with your Figma account. You only need this for `figma-to-block`.

<details>
<summary>Alternative: install straight from GitHub without cloning (advanced)</summary>

This only works if terminal `git` can already read private repos. That means you've signed in with the GitHub CLI
(`gh auth login`) or set up an SSH key or personal access token; a normal GitHub password is **rejected**.

```bash
claude plugin marketplace add WebTeamET/wordpress-sage-toolkit
claude plugin install sage-wp-toolkit@wordpress-sage-toolkit --scope user
```

If it fails with `Authentication failed`, use the GitHub Desktop steps above.
</details>

### Moving from an older edition

If you had the older `sage-wp-toolkit-local` folder edition or the original `sage-gutenberg-block-wp-toolkit`, remove it
**before** step 2 so the two copies don't clash. Ignore any "not found" messages:

```bash
claude plugin uninstall sage-wp-toolkit@sage-wp-toolkit-local --scope user
claude plugin marketplace remove sage-wp-toolkit-local
claude plugin uninstall sage-wp-toolkit@sage-gutenberg-block-wp-toolkit --scope user
claude plugin marketplace remove sage-gutenberg-block-wp-toolkit
```

---

## Per-project setup

Plugins can't load project-wide guidance on their own, so each Sage project gets a `CLAUDE.md`:

1. Copy `templates/CLAUDE.md.template` from your cloned folder into the theme project's root and rename it to `CLAUDE.md`.
2. Fill in the placeholders: `<CLIENT_NAME>`, `<FIGMA_FILE_URL>`, `<THEME_FOLDER>`, `<TEXT_DOMAIN>`, `<BLOCK_NAMESPACE>`.
3. Keep credentials out of it. Write `[API_KEY]`-style placeholders and never paste real tokens or passwords.

---

## Security scan (PolinRider / supply chain)

Run this **before** `npm install`, `npm ci`, `npm run dev|build` or `composer install` whenever you pull, clone or unzip code.
It is read-only: it changes nothing, makes no network calls and runs no project code.

```bash
bash "$HOME/Documents/wordpress-sage-toolkit/plugins/sage-wp-toolkit/skills/security-hardening/scripts/supply-chain-scan.sh" /path/to/theme
```

- Exit `0` → clean.
- Exit `1` → **stop**. Review every flagged line before building anything.

The `make-acorn-block` and `figma-to-block` commands run this scan for you.

---

## Getting updates

When someone pushes a new version:

1. In GitHub Desktop, select `wordpress-sage-toolkit` → **Fetch origin** → **Pull origin**.
2. Run `claude plugin marketplace update wordpress-sage-toolkit`
3. Restart Claude Code. `claude plugin list` shows the new version number.

---

## Troubleshooting

| Problem | Fix |
|---|---|
| `Authentication failed` / `Password authentication is not supported` | Terminal git isn't signed in. Use the GitHub Desktop install (Step 1). |
| Repo isn't listed in GitHub Desktop's clone window | Your GitHub account doesn't have access yet. Ask a WebTeamET admin. |
| `/sage-wp-toolkit:` commands don't appear | Restart Claude Code. Then check `claude plugin list` shows the plugin as **enabled**; if it is disabled, run `claude plugin enable sage-wp-toolkit@wordpress-sage-toolkit`. |
| Two copies of the plugin / odd behaviour | An older edition is still installed. See *Moving from an older edition*. |
| `figma-to-block` says Figma is not connected | Run `/mcp` → **figma** → sign in. |
| `bash: command not found` on Windows | Run the scan from **Git Bash** or WSL instead of PowerShell or CMD. |
| `node: command not found` | Install Node.js 20+ (LTS) from nodejs.org. Only the block-list and performance helpers need it. |
| Startup rules don't appear in a Sage project | Start Claude Code from the project folder (or its parent), and check that the theme's `composer.json` requires `roots/acorn`. On Windows, Claude Code needs Git Bash installed to run hooks. |
| Plugin stopped working after moving the cloned folder | Run `claude plugin marketplace remove wordpress-sage-toolkit`, then repeat Step 2 with the new path. |

---

## Uninstall

```bash
claude plugin uninstall sage-wp-toolkit@wordpress-sage-toolkit --scope user
claude plugin marketplace remove wordpress-sage-toolkit
```

Then delete the cloned folder if you no longer need it.

---

## Making changes (maintainers)

1. Edit the files in your cloned folder: skills are `plugins/sage-wp-toolkit/skills/<name>/SKILL.md` and commands are `plugins/sage-wp-toolkit/commands/<name>.md`. Restart Claude Code to try the changes; the plugin is read from this folder.
2. When a skill runs a bundled script, write the path as `${CLAUDE_PLUGIN_ROOT}/skills/<name>/scripts/<file>`, never a relative path. Relative paths break once the plugin is installed.
3. Bump `version` in `plugins/sage-wp-toolkit/.claude-plugin/plugin.json` and add an entry to `CHANGELOG.md`.
4. Check the manifests: `claude plugin validate .` (one warning about `contributors` is expected and harmless).
5. Regenerate the checksum file from the repo root:

   ```bash
   find . -type f ! -path './.git/*' ! -name SHA256SUMS.txt ! -name .DS_Store | LC_ALL=C sort | xargs shasum -a 256 > SHA256SUMS.txt
   ```

6. In GitHub Desktop, write a summary such as `feat(skills): add …` or `fix(commands): …`, click **Commit to main**, then **Push origin**.

To check that a copy hasn't been tampered with (for example, a downloaded zip): `shasum -a 256 -c SHA256SUMS.txt`.

### Adding another plugin later

Create `plugins/<name>/` with its own `.claude-plugin/plugin.json`, then add an entry to the `plugins` array in
`.claude-plugin/marketplace.json` with `"source": "./plugins/<name>"`.

### Ground rules for this repo

- No credentials, tokens, `.env` files or `.claude/settings.local.json`. Use the Figma MCP sign-in, never a pasted token.
- No client names, client code or client data in examples. Use placeholders such as `my-theme` and `<CLIENT_NAME>`.
- No dependencies. The plugin is Markdown plus a few read-only scripts, and it should stay that way.

---

## Repository structure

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
├── SHA256SUMS.txt                       # file checksums (regenerate on every change)
└── README.md
```

## Contributors

- Encircle Technologies web team
- [Nimesh Gorfad](https://github.com/nimeshgorfad) (original toolkit)
