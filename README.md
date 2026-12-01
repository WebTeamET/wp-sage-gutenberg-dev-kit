# WordPress Sage Toolkit

A Claude Code marketplace from Encircle Technologies for **Sage 11 WordPress themes** (Blade + Tailwind v4 + Vite + Acorn).
Install it once and Claude follows the same rules on every Sage project: blocks that look and edit like the frontend,
secure PHP by default, and a supply-chain scan before anything gets built.

**Current version: 1.2.0.** See [`CHANGELOG.md`](CHANGELOG.md).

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

| Command | Use it to |
|---|---|
| `/sage-wp-toolkit:make-acorn-block` | Scaffold a dynamic Gutenberg block (PHP class + Blade view + JSX editor + CSS) from raw HTML and notes. |
| `/sage-wp-toolkit:figma-to-block` | Scaffold a block from a Figma URL, with screenshot verification. Needs Figma connected (see below). |
| `/sage-wp-toolkit:add-branding-section` | Add a settings section to the Appearance → Branding admin page (all 5 layers). |

### Bundled Figma MCP

The plugin wires up Figma's official MCP server (`https://mcp.figma.com/mcp`). Each person signs in with their own
Figma account, and no tokens are shared or stored in this repo.

---

## Requirements

- [Claude Code](https://claude.com/claude-code), recent version (`claude --version`)
- Read access to this private repo (`WebTeamET/wordpress-sage-toolkit`)
- For theme work: PHP 8.2+, Node 20+, Composer

---

## Installation

The repo is **private**, so Claude Code needs your GitHub access to download it. Pick one option.

### Option A — install straight from GitHub (simplest)

Your terminal's `git` must already be signed in to GitHub. A quick check is `git ls-remote https://github.com/WebTeamET/wordpress-sage-toolkit.git`, which should list branches rather than ask for a password.

```bash
claude plugin marketplace add WebTeamET/wordpress-sage-toolkit
claude plugin install sage-wp-toolkit@wordpress-sage-toolkit --scope user
```

### Option B — clone with GitHub Desktop, then install from the folder

Use this when GitHub Desktop is signed in but terminal `git` is not.

1. GitHub Desktop → **File → Clone Repository → GitHub.com** tab → pick `WebTeamET/wordpress-sage-toolkit` → **Clone**.
2. Install from the cloned folder (change the path to where you cloned it):

```bash
claude plugin marketplace add "/path/to/wordpress-sage-toolkit"
claude plugin install sage-wp-toolkit@wordpress-sage-toolkit --scope user
```

`--scope user` turns the plugin on for every project on your machine.

### After installing

1. Restart Claude Code.
2. Run `/plugin` and check that `sage-wp-toolkit` is listed and enabled.
3. Run `/mcp`, choose **figma** and sign in. You only need this for `/sage-wp-toolkit:figma-to-block`.

### Moving from the local edition (1.1.0-local)

If you installed the older `sage-wp-toolkit-local` folder edition, remove it first so the two copies don't clash:

```bash
claude plugin uninstall sage-wp-toolkit@sage-wp-toolkit-local --scope user
claude plugin marketplace remove sage-wp-toolkit-local
```

If the original GitHub version is still there too:

```bash
claude plugin uninstall sage-wp-toolkit@sage-gutenberg-block-wp-toolkit --scope user
claude plugin marketplace remove sage-gutenberg-block-wp-toolkit
```

Then follow Option A or B above. Commands keep the same names.

---

## Per-project setup

Plugins can't load project-wide guidance on their own, so each Sage project gets a `CLAUDE.md`:

1. Copy [`templates/CLAUDE.md.template`](templates/CLAUDE.md.template) into the theme project's root as `CLAUDE.md`.
2. Fill in the placeholders: `<CLIENT_NAME>`, `<FIGMA_FILE_URL>`, `<THEME_FOLDER>`, `<TEXT_DOMAIN>`, `<BLOCK_NAMESPACE>`.
3. Keep credentials out of it. Write `[API_KEY]`-style placeholders and never paste real tokens or passwords.

---

## Security scan (PolinRider / supply chain)

Run this **before** `npm install`, `npm ci`, `npm run dev|build` or `composer install` whenever you pull, clone or unzip code.
It is read-only: it changes nothing, makes no network calls and runs no project code.

```bash
bash plugins/sage-wp-toolkit/skills/security-hardening/scripts/supply-chain-scan.sh /path/to/theme
```

- Exit `0` → clean.
- Exit `1` → **stop**. Review every flagged line before building anything.

The `make-acorn-block` and `figma-to-block` commands run this scan for you.

---

## Keeping it up to date (team members)

When a new version is pushed:

```bash
claude plugin marketplace update wordpress-sage-toolkit
```

Then restart Claude Code. If you used Option B, pull in GitHub Desktop first (**Fetch origin → Pull**), then run the update.

---

## Making changes (maintainers)

1. Edit the files: skills are `plugins/sage-wp-toolkit/skills/<name>/SKILL.md` and commands are `plugins/sage-wp-toolkit/commands/<name>.md`.
2. Test locally by pointing a marketplace at your working folder (`claude plugin marketplace add "/path/to/your/clone"`), then restart Claude Code.
3. Bump `version` in `plugins/sage-wp-toolkit/.claude-plugin/plugin.json` and add an entry to `CHANGELOG.md`.
4. Regenerate the checksum file from the repo root:

   ```bash
   find . -type f ! -path './.git/*' ! -name SHA256SUMS.txt ! -name .DS_Store | LC_ALL=C sort | xargs shasum -a 256 > SHA256SUMS.txt
   ```

5. Commit and push with GitHub Desktop, with a message such as `feat(skills): add …` or `fix(commands): …`.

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
│       └── skills/                      # auto-loaded skills (+ references, scripts)
├── templates/CLAUDE.md.template         # per-project CLAUDE.md starting point
├── CHANGELOG.md
├── SHA256SUMS.txt                       # file checksums (regenerate on every change)
└── README.md
```

## Contributors

- Encircle Technologies web team
- [Nimesh Gorfad](https://github.com/nimeshgorfad) (original toolkit)
