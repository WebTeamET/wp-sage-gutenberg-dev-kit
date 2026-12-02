---
description: Optional — save, check or remove a Google PageSpeed API key for speed-optimize (copy the key first; it is never shown)
argument-hint: "[status|remove]"
---

# PageSpeed API key (optional)

A key is **optional**. `/sage-wp-toolkit:speed-optimize` works without one; a key only gives the user their own daily
PageSpeed quota instead of the free shared one.

Arguments: `$ARGUMENTS`

Run exactly one of these with the Bash tool and show the user its output as-is:

- no argument → `bash "${CLAUDE_PLUGIN_ROOT}/skills/speed-optimization/scripts/set-psi-key.sh"`
- `status` → `bash "${CLAUDE_PLUGIN_ROOT}/skills/speed-optimization/scripts/set-psi-key.sh" --status`
- `remove` → `bash "${CLAUDE_PLUGIN_ROOT}/skills/speed-optimization/scripts/set-psi-key.sh" --remove`

The script reads the key from the clipboard, checks it with Google, saves it privately
(`~/.config/sage-wp-toolkit/psi-api-key`, only the user can read it, outside every project) and never prints it.

Rules:
- **Never** ask the user to paste the key into the chat, and never read, print or `cat` the key file.
- If the user pasted a key into the chat anyway: don't repeat it, tell them to delete that key in Google Cloud →
  Credentials and create a new one, because chat text is stored.
- If the script says "No API key on the clipboard": tell the user — "Copy the key in Google Cloud (Credentials → your key →
  Show key → copy), then run `/sage-wp-toolkit:pagespeed-key` again."
- If it reports a Google Cloud setting problem, repeat its one-line fix in plain words. Nothing else to do.
- No key and no wish to create one? That's fine — say so, and that speed-optimize will still measure.
