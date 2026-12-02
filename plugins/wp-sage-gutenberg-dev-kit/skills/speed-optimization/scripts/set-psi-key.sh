#!/usr/bin/env bash
# set-psi-key.sh — OPTIONAL. Save a Google PageSpeed Insights API key for /wp-sage-gutenberg-dev-kit:speed-optimize.
# Everything works without a key; a key only gives you your own daily quota instead of the shared free one.
#
# Safe by design:
#   - reads the key from the clipboard (copy it first) or a hidden prompt — never from the command line
#   - checks it with Google (key sent in a header, not in the URL)
#   - stores it in ~/.config/wp-sage-gutenberg-dev-kit/psi-api-key, readable only by you, outside every project (never committed)
#   - never prints the key (only a masked form like AIza…1a2B) and clears the clipboard after saving
#
#   bash set-psi-key.sh             save a key (copy it first)
#   bash set-psi-key.sh --status    is a key saved?
#   bash set-psi-key.sh --remove    delete the saved key
#
# Exit 0 = saved / status shown · 1 = not saved (reason printed) · 2 = usage error · 3 = no key on the clipboard
set -u

DIR="${XDG_CONFIG_HOME:-$HOME/.config}/wp-sage-gutenberg-dev-kit"
FILE="$DIR/psi-api-key"
KEY_RE='^AIza[0-9A-Za-z_-]{35}$'

mask() { local k="$1"; printf '%s…%s' "${k:0:4}" "${k: -4}"; }

case "${1:-}" in
  --status)
    if [ -s "$FILE" ]; then echo "PageSpeed API key: saved ($(mask "$(cat "$FILE")"))"; else echo "PageSpeed API key: not saved — that's fine, the toolkit works without one."; fi
    [ -n "${PSI_API_KEY:-}" ] && echo "Note: the PSI_API_KEY environment variable is also set; it is used first."
    exit 0 ;;
  --remove)
    rm -f "$FILE" && echo "Saved PageSpeed API key removed."
    exit 0 ;;
  "") ;;
  *) echo "usage: set-psi-key.sh [--status|--remove]"; exit 2 ;;
esac

clean() { printf '%s' "$1" | tr -d '[:space:]"'"'"; }

# 1. Clipboard — works from Claude Code's "!" prompt, where you can't type into a script.
FROM_CLIPBOARD=0
KEY=""
if command -v pbpaste >/dev/null 2>&1; then KEY=$(pbpaste 2>/dev/null)                       # macOS
elif [ -r /dev/clipboard ]; then KEY=$(cat /dev/clipboard 2>/dev/null)                        # Git Bash on Windows
elif command -v wl-paste >/dev/null 2>&1; then KEY=$(wl-paste 2>/dev/null)                    # Linux Wayland
elif command -v xclip >/dev/null 2>&1; then KEY=$(xclip -o -selection clipboard 2>/dev/null)  # Linux X11
fi
KEY=$(clean "$KEY")
if printf '%s' "$KEY" | grep -Eq "$KEY_RE"; then
  FROM_CLIPBOARD=1
else
  KEY=""
  # 2. Hidden prompt, only in a real terminal.
  if [ -t 0 ]; then
    printf 'Paste your PageSpeed API key (it stays hidden), then press Enter: '
    read -rs KEY; echo
    KEY=$(clean "$KEY")
  else
    echo "NO_KEY_ON_CLIPBOARD: no PageSpeed API key is copied right now."
    exit 3
  fi
fi
printf '%s' "$KEY" | grep -Eq "$KEY_RE" || { echo "That doesn't look like a Google API key (starts with AIza, 39 characters). Nothing saved."; exit 1; }

# 3. Check with Google. An intentionally invalid page URL makes the call return in ~1 s without using a real test;
#    Google checks the key first, so a key problem is reported before the URL problem.
echo "Checking the key with Google…"
RESP=$(printf 'header = "X-Goog-Api-Key: %s"\n' "$KEY" | curl -s --max-time 30 -K - \
  "https://www.googleapis.com/pagespeedonline/v5/runPagespeed?url=not-a-url" 2>/dev/null)
if [ -z "$RESP" ]; then
  echo "Couldn't reach Google (offline?). Nothing saved — try again when online."; exit 1
fi
case "$RESP" in
  *API_KEY_INVALID*|*"API key not valid"*)
    echo "Google says this key is not valid. Copy it again from Google Cloud → Credentials. Nothing saved."; exit 1 ;;
  *SERVICE_DISABLED*|*"has not been used"*|*"is disabled"*)
    echo "The key works, but the PageSpeed Insights API is not enabled in its project."
    echo "Google Cloud → APIs & Services → Library → \"PageSpeed Insights API\" → Enable, then run this again. Nothing saved."; exit 1 ;;
  *API_KEY_SERVICE_BLOCKED*|*"are blocked"*)
    echo "This key is restricted to other APIs. In Google Cloud → Credentials → the key → API restrictions, add \"PageSpeed Insights API\". Nothing saved."; exit 1 ;;
  *API_KEY_HTTP_REFERRER_BLOCKED*|*API_KEY_IP_ADDRESS_BLOCKED*|*"referer"*)
    echo "This key has an application restriction (websites / IP) that blocks the terminal. Set Application restrictions to None"
    echo "(keep the API restriction to PageSpeed Insights API). Nothing saved."; exit 1 ;;
esac

# 4. Save — only you can read the file.
mkdir -p "$DIR" && chmod 700 "$DIR"
( umask 077; printf '%s\n' "$KEY" > "$FILE" )
chmod 600 "$FILE"

if [ "$FROM_CLIPBOARD" -eq 1 ]; then
  if command -v pbcopy >/dev/null 2>&1; then printf '' | pbcopy
  elif [ -w /dev/clipboard ]; then printf '' > /dev/clipboard
  fi
  CLIP=" Clipboard cleared."
else
  CLIP=""
fi
echo "Saved ✓  PageSpeed API key $(mask "$KEY") is ready. No restart needed.$CLIP"
echo "Remove it any time: bash set-psi-key.sh --remove"
exit 0
