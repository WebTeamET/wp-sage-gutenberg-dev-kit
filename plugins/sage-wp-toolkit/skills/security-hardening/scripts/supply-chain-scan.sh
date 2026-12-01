#!/usr/bin/env bash
# supply-chain-scan.sh — READ-ONLY PolinRider / supply-chain check for a theme or repo.
# Run BEFORE npm install / npm ci / npm run dev|build / composer install after any pull, clone or unzip.
# Changes nothing, needs no network, runs no project code.
#
#   bash supply-chain-scan.sh [dir]      (default: current directory)
#
# Exit 0 = nothing found · 1 = findings to review (do not build until reviewed) · 2 = usage error
set -u

DIR="${1:-.}"
[ -d "$DIR" ] || { echo "usage: supply-chain-scan.sh [dir]"; exit 2; }
cd "$DIR" || exit 2

FOUND=0
hit() { FOUND=1; printf '  ! %s\n' "$1"; }
section() { printf '\n== %s\n' "$1"; }

# Folders that are installed/generated, not authored — scanned separately or skipped.
PRUNE='-name node_modules -o -name vendor -o -name .git -o -name build -o -name dist -o -name .cache'

# 1. Build/config files — where PolinRider hides its payload
section "1. Build config files"
CONFIGS=$(find . \( $PRUNE \) -prune -o -type f \( \
    -name '*.config.js' -o -name '*.config.mjs' -o -name '*.config.cjs' -o -name '*.config.ts' \
    -o -name 'webpack*.js' -o -name 'gulpfile.js' -o -name '.eslintrc*' -o -name 'eslint.config.*' \
    -o -name 'package.json' -o -name 'composer.json' -o -name '.npmrc' -o -name '.yarnrc*' \) -print 2>/dev/null)
if [ -z "$CONFIGS" ]; then
  echo "  (no config files found)"
else
  echo "$CONFIGS" | sed 's/^/  - /'
fi

SUSPECT='eval\(|new Function|Function\(|child_process|spawn\(|execSync|exec\(|detached|fromCharCode|atob\(|_0x[0-9a-fA-F]{4}|global\[|globalThis\[|base64|eth_call|eth_getTransaction|jsonrpc|trongrid|bsc-dataseed|aptoslabs|infura|alchemy|\.onion|https?\.get\(|fetch\(|require\(.https?'

section "2. Suspicious code, long lines and whitespace padding in config files"
OUT=$(echo "$CONFIGS" | while IFS= read -r f; do
  [ -n "$f" ] || continue
  # long lines (payload squeezed onto one line)
  awk -v f="$f" 'length > 300 { printf "  ! %s:%d  line is %d chars long\n", f, NR, length }' "$f"
  # code pushed far right with whitespace
  awk -v f="$f" '/[ \t]{60,}[^ \t]/ { printf "  ! %s:%d  content hidden after a long run of whitespace\n", f, NR }' "$f"
  case "$f" in
    (*package.json|*composer.json|*.npmrc|*.yarnrc*) ;;
    (*) grep -nE "$SUSPECT" "$f" 2>/dev/null | sed -E "s/[[:space:]]+/ /g" | cut -c1-200 | sed "s#^#  ! $f:#" ;;
  esac
done)
if [ -n "$OUT" ]; then echo "$OUT"; FOUND=1; else echo "  none"; fi

section "3. package.json lifecycle scripts (run automatically on install)"
OUT=$(echo "$CONFIGS" | grep 'package.json$' | while IFS= read -r p; do
  grep -nE '"(preinstall|install|postinstall|prepare|prepublish)"[[:space:]]*:' "$p" 2>/dev/null \
    | cut -c1-200 | sed "s#^#  ! $p:#"
done)
if [ -n "$OUT" ]; then echo "$OUT"; echo "    → install-time scripts run automatically: read them before installing"; FOUND=1; else echo "  none"; fi

section "4. Obfuscated / dangerous code in theme source (PHP + JS, excluding vendor/node_modules/build)"
OUT=$(find . \( $PRUNE \) -prune -o -type f \( -name '*.php' -o -name '*.js' -o -name '*.mjs' -o -name '*.cjs' -o -name '*.jsx' \) -print 2>/dev/null \
  | while IFS= read -r f; do
  grep -nE 'eval\(|base64_decode\(|gzinflate\(|str_rot13\(|create_function|assert\(\$|preg_replace\(.*/e|_0x[0-9a-fA-F]{4}|fromCharCode|\\x[0-9a-fA-F]{2}\\x[0-9a-fA-F]{2}\\x[0-9a-fA-F]{2}' "$f" 2>/dev/null | sed -E "s/[[:space:]]+/ /g" | cut -c1-200 | sed "s#^#  ! $f:#"
  # inline SVG artwork is legitimately long; the patterns above still check those lines
  awk -v f="$f" 'length > 1000 && !/<svg|<path|[ \t]d="[Mm]|viewBox|data:image\// { printf "  ! %s:%d  line is %d chars long\n", f, NR, length }' "$f"
done)
if [ -n "$OUT" ]; then echo "$OUT"; FOUND=1; else echo "  none"; fi

section "5. Git history (forced updates + recent config changes)"
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  F=$(git reflog --date=iso 2>/dev/null | grep -i 'forced' | head -5)
  [ -n "$F" ] && { echo "$F" | sed 's/^/  /'; hit "forced update in reflog — review the diff before building"; }
  echo "  config/package changes in the last 30 days:"
  git log --since="30 days ago" --format='    %h %ad %an  %s' --date=short -- '*.config.*' 'package.json' 'composer.json' 2>/dev/null | head -20
else
  echo "  (not a git checkout — skipped)"
fi

section "6. Detached node processes on this machine (parent = PID 1)"
P=$(ps -axo pid,ppid,lstart,command 2>/dev/null | awk '$2==1 && /[n]ode/')
if [ -n "$P" ]; then echo "$P" | cut -c1-200 | sed 's/^/  /'; hit "detached node process — confirm it is yours (e.g. a dev server)"; else echo "  none"; fi

printf '\n'
if [ "$FOUND" -eq 0 ]; then
  echo "RESULT: clean — no supply-chain markers found."
  exit 0
fi
echo "RESULT: FINDINGS — do NOT run npm/composer/build until every line above is reviewed."
exit 1
