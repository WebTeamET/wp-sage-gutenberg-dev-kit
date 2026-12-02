#!/usr/bin/env bash
# sage-session-end.sh: SessionEnd hook for wp-sage-gutenberg-dev-kit.
# On /logout only, deletes the optional PageSpeed API key saved by the pagespeed-key skill, so the next person who
# logs in to Claude Code on this computer has to add their own. Any other session end (exit, /clear) keeps the key.
# Prints nothing (zero tokens), no network, touches only that one file.
set -u

INPUT=$(cat 2>/dev/null || true)
# Claude Code sends JSON on stdin, e.g. {"hook_event_name":"SessionEnd","reason":"logout",...}
if printf '%s' "$INPUT" | grep -Eq '"reason"[[:space:]]*:[[:space:]]*"logout"'; then
  rm -f "${XDG_CONFIG_HOME:-$HOME/.config}/wp-sage-gutenberg-dev-kit/psi-api-key"
fi
exit 0
