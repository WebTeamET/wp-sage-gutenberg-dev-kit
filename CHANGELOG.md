# Changelog

All notable changes to the `sage-wp-toolkit` plugin. Versions match `plugins/sage-wp-toolkit/.claude-plugin/plugin.json`.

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
