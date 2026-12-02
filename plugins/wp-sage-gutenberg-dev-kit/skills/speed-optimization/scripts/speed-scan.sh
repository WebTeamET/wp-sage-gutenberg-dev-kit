#!/usr/bin/env bash
# speed-scan.sh — READ-ONLY static scan of a Sage / Radicle theme for common speed problems.
# Prints HINTS with file:line. A hint is not a fix: each one still needs evidence in the PageSpeed/Lighthouse
# report before anything is changed. Changes nothing, no network, runs no project code.
#
#   bash speed-scan.sh [theme-dir]      (default: current directory; Radicle: the repo root)
#
# Exit 0 = scan finished · 2 = usage error
set -u

DIR="${1:-.}"
[ -d "$DIR" ] || { echo "usage: speed-scan.sh [theme-dir]"; exit 2; }
cd "$DIR" || exit 2

VIEWS="resources/views"
[ -d "$VIEWS" ] || { echo "No resources/views here — pass the Sage theme folder (or Radicle repo root)."; exit 2; }
EXCL='--exclude-dir=node_modules --exclude-dir=vendor --exclude-dir=public --exclude-dir=build --exclude-dir=dist --exclude-dir=.git'
MAX=12   # max locations printed per hint

section() { printf '\n== %s\n' "$1"; }
show() {  # show <count-label> ; reads matches from stdin
  local data n
  data=$(cat)
  n=$(printf '%s' "$data" | grep -c . || true)
  if [ "$n" -eq 0 ]; then echo "  ok (0)"; else echo "  $n hit(s) — $1"; printf '%s\n' "$data" | head -n "$MAX" | sed 's/^/    /'; fi
}

echo "Speed scan: $(pwd)"
[ -f public/hot ] && echo "  ! public/hot exists: Vite DEV mode is on — local measurements are not production numbers."

section "1. <img> without loading= (single-line tags; confirm multi-line tags by reading)"
grep -rnE '<img\b' $EXCL "$VIEWS" | grep -v 'loading=' | show "add loading=\"lazy\" only where the data proves below the fold; LCP image gets fetchpriority=\"high\""

section "2. loading=\"lazy\" inside hero / banner partials (must NEVER be lazy if it is the LCP)"
grep -rlnE 'loading=.lazy' $EXCL "$VIEWS" | grep -iE 'hero|banner|masthead|slider' | show "check against the report's LCP element"

section "3. <img> printing the full-size original (['url'])"
grep -rnE "<img\b[^>]*\[['\"]url['\"]\]" $EXCL "$VIEWS" | show "point src at a size WordPress already made (\$img['sizes']['large'])"

section "4. fetchpriority / preload already in place"
{ grep -rnE 'fetchpriority' $EXCL "$VIEWS" app 2>/dev/null; grep -rnE 'wp_preload_resources|rel=.preload' $EXCL app "$VIEWS" 2>/dev/null; } | show "existing LCP work — reuse it, don't duplicate"

section "5. External font CSS (render-blocking)"
grep -rnE 'fonts\.googleapis\.com|fonts\.gstatic\.com|use\.typekit\.net|fonts\.bunny\.net' $EXCL app resources config 2>/dev/null | show "self-host (license permitting) with font-display: swap"

section "6. @font-face without font-display"
grep -rlnE '@font-face' $EXCL resources 2>/dev/null | while read -r f; do grep -q 'font-display' "$f" || echo "$f"; done | show "add font-display: swap"

section "7. Heavy / whole-library JS imports"
grep -rnE "from ['\"](swiper/bundle|lodash|gsap/all|jquery)['\"]|^import .*['\"]@fancyapps/ui[^'\"]*['\"]" $EXCL resources/js 2>/dev/null | show "import only used modules; dynamic import() where the feature exists"
grep -rlnE "import Swiper from ['\"]swiper['\"]" $EXCL resources/js 2>/dev/null | while read -r f; do grep -q 'swiper/modules' "$f" || echo "$f: Swiper core without Swiper.use([...modules]) — check what is used"; done | show "Swiper modules"

section "8. <script src> in Blade without defer / async / type=module"
grep -rnE '<script\b[^>]*\bsrc=' $EXCL "$VIEWS" | grep -vE 'defer|async|type=.module' | show "render-blocking script tag; also check it is not enqueued twice"

section "9. Plugin assets printed directly in templates (duplicate-load risk)"
grep -rnE "(src|href)=[^>]*(plugins|content/plugins)/" $EXCL "$VIEWS" | show "if the plugin also enqueues it, the file loads twice"

section "10. Blocking iframes / autoplay video"
{ grep -rnE '<iframe\b' $EXCL "$VIEWS" | grep -v 'loading='; grep -rnE '<video\b[^>]*autoplay' $EXCL "$VIEWS" | grep -v 'preload=.none'; } | show "lazy iframes below the fold; video hero = poster <img> first, video after first paint"

section "11. theme.json / Tailwind preset copy (vite.config.js)"
if [ -f vite.config.js ] || [ -f vite.config.ts ]; then
  CFG=$(ls vite.config.* | head -1)
  if grep -q 'wordpressThemeJson' "$CFG"; then
    grep -nE 'disableTailwind(Colors|FontSizes|Fonts)' "$CFG" | sed 's/^/  /' || true
    grep -qE 'disableTailwindColors: *true' "$CFG" || echo "  hint: Tailwind colours are copied into theme.json (large inline global styles). Disable only after proving no content uses has-*-color presets."
  else echo "  wordpressThemeJson not used"; fi
fi
[ -f theme.json ] && echo "  theme.json size: $(wc -c < theme.json | tr -d ' ') bytes"

section "12. Conditional asset loading already present"
grep -rnE 'woocommerce_enqueue_styles|wp_dequeue_(script|style)|script_loader_tag|should_load_separate_core_block_assets' $EXCL app 2>/dev/null | show "existing — extend, don't duplicate"

section "13. PHP sessions / cookies for every visitor (page-cache killers)"
PLUG=""
for p in ../../plugins ../../../plugins public/content/plugins web/app/plugins; do [ -d "$p" ] && PLUG="$p" && break; done
grep -rnE 'session_start\(' $EXCL app 2>/dev/null | show "theme starts a PHP session"
[ -n "$PLUG" ] && grep -rlE 'session_start\(' --include='*.php' "$PLUG" 2>/dev/null | awk -F/ '{for(i=1;i<=NF;i++) if($i=="plugins"){print $(i+1); break}}' | sort -u | show "plugins that CAN start sessions — confirm with measure-server.sh (PHPSESSID on an anonymous visit)"

section "14. Logic in Blade (@php) — keep new logic in app/filters.php"
grep -rcE '@php' $EXCL "$VIEWS" | grep -v ':0$' | sort -t: -k2 -nr | show "info only"

section "15. Large theme assets (> 300 KB)"
find resources -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.gif' -o -iname '*.webp' -o -iname '*.mp4' -o -iname '*.woff*' -o -iname '*.ttf' \) -size +300k 2>/dev/null | show "theme files only; uploads are checked from the report (image replacement = last option)"

echo
echo "Done. Hints only — act on a hint only when the PageSpeed/Lighthouse report shows its cost."
exit 0
