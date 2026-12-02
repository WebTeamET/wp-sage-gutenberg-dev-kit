#!/usr/bin/env bash
# sage-session-start.sh: SessionStart hook for sage-wp-toolkit.
# READ-ONLY: no network, changes nothing, runs no project code. Its stdout becomes session context.
# It only prints when the project is a Sage / Acorn theme, so other projects pay zero tokens.
set -u

ROOT="${CLAUDE_PROJECT_DIR:-$PWD}"
PLUGIN="${CLAUDE_PLUGIN_ROOT:-}"

# Find a composer.json that requires roots/acorn: in the project root or in common theme locations.
# These are fixed glob depths, not a recursive search, so the hook stays fast on big sites (uploads, node_modules).
THEME=""
for f in "$ROOT/composer.json" \
         "$ROOT"/*/composer.json \
         "$ROOT"/wp-content/themes/*/composer.json \
         "$ROOT"/web/wp-content/themes/*/composer.json \
         "$ROOT"/web/app/themes/*/composer.json \
         "$ROOT"/*/wp-content/themes/*/composer.json; do
  [ -f "$f" ] || continue
  if grep -q '"roots/acorn"' "$f" 2>/dev/null; then THEME="$(dirname "$f")"; break; fi
done
[ -n "$THEME" ] || exit 0

SCAN="${PLUGIN:+$PLUGIN/skills/security-hardening/scripts/supply-chain-scan.sh}"

cat <<MSG
[sage-wp-toolkit] Sage / Acorn theme detected at: $THEME
These toolkit rules are ACTIVE for this whole session. Load the named skill before the matching work.

1. Gutenberg blocks → sage-wp-toolkit:gutenberg-editor-parity (MANDATORY, overrides other block habits).
   Editor = frontend (apiVersion 3, same tags/classes as the Blade view, theme CSS loaded in the editor iframe).
   All text is inline RichText, images are click-to-replace, links go in BlockControls, the sidebar holds settings only,
   repeaters are InnerBlocks, and ServerSideRender is only for query-driven output.
   New blocks: use /sage-wp-toolkit:make-acorn-block (HTML) or /sage-wp-toolkit:figma-to-block (Figma).
   Never call a block done until the skill's Done check passes: npm run build succeeds, and the block
   inserts and reloads with no "unexpected or invalid content" warning.
2. PHP that handles requests or prints data → sage-wp-toolkit:security-hardening (MANDATORY).
   Nothing unauthenticated writes or injects: nonce + capability on every write; REST permission_callback
   returns true, false or WP_Error; sanitize on input, escape on output; script fields only for unfiltered_html users.
3. Supply chain (PolinRider): before npm install/ci, npm run dev/build or composer install after any pull,
   clone or unzip, run the read-only scan and STOP on exit 1:
   bash "${SCAN:-<plugin>/skills/security-hardening/scripts/supply-chain-scan.sh}" "$THEME"
   Install with npm ci --ignore-scripts / composer install --no-scripts --no-plugins. Never use --force.
4. Any HTML / CSS / JS edit → sage-wp-toolkit:frontend-code-rules.
5. ACF → read wordpress-sage-theme references/acf.md "Safety rules" before changing field groups or ACF JSON.
6. Never write credentials, tokens or client personal data into code, commits or chat; use [API_KEY]-style placeholders.
7. Speed / PageSpeed / Core Web Vitals work → sage-wp-toolkit:speed-optimization (evidence from the report only,
   live server timing, zero layout/function change, max 2 attempts per fix). Full run: /sage-wp-toolkit:speed-optimize.
MSG
exit 0
