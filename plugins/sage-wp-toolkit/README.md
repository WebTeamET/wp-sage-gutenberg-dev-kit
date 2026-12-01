# Sage WP Toolkit

Claude Code plugin for Sage 11 (Blade + Tailwind v4 + Vite + Acorn) WordPress theme projects.

## What's inside

**Skills** (auto-invoked by Claude when the task matches — no need to call them by name):
- `frontend-code-rules` — mandatory HTML/CSS/JS conventions (tokens, breakpoints, markup structure, a11y, perf). Triggers on any HTML/CSS/JS write or edit.
- `wordpress-sage-theme` — Sage/Blade/ACF patterns, theme scaffolding, template hierarchy.
- `wp-block-development` — Gutenberg block internals: attributes, deprecations, inner blocks, dynamic rendering.
- `wp-performance` — diagnostics for autoload options, cron, DB queries, object cache, `wp-cli` profiling.
- `gutenberg-editor-parity` — **mandatory** for every block: editor canvas looks like the frontend, all text edited inline with `RichText`, images click-to-replace, links in the toolbar, sidebar = settings only, repeaters = `InnerBlocks`.
- `security-hardening` — **mandatory**: (A) nothing unauthenticated can write or inject (AJAX, REST, forms, script fields, block attributes); (B) PolinRider supply-chain defence with a read-only `scripts/supply-chain-scan.sh` that must pass before any npm/composer/build command.

**Commands** (invoke explicitly):
- `/sage-wp-toolkit:make-acorn-block` — scaffold a dynamic Gutenberg block from raw HTML + notes.
- `/sage-wp-toolkit:figma-to-block` — scaffold a block from a Figma URL via Figma MCP.
- `/sage-wp-toolkit:add-branding-section` — add a new settings section to a branding admin page, following the standard 5-layer pattern.

**Bundled MCP server:**
- `figma` — Figma's remote MCP endpoint (`https://mcp.figma.com/mcp`) ships with the plugin. Each user authenticates their own Figma account via `/mcp` on first use — no shared tokens. `figma-to-block` refuses to run (with a "Figma is not connected" error) until this is authenticated.

## Install

Clone the repo with GitHub Desktop, then install from the cloned folder (full steps, Windows notes and troubleshooting are in the top-level `README.md`):

```
claude plugin marketplace add "/path/to/wordpress-sage-toolkit"
claude plugin install sage-wp-toolkit@wordpress-sage-toolkit --scope user
```

## Per-project setup

This plugin ships reusable skills/commands only — it does **not** carry a CLAUDE.md (plugins can't auto-load project-wide guidance). Copy `templates/CLAUDE.md.template` from your cloned repo folder into your new project's root as `CLAUDE.md` and fill in the placeholders (`<CLIENT_NAME>`, `<THEME_FOLDER>`, `<BLOCK_NAMESPACE>`, etc.).
