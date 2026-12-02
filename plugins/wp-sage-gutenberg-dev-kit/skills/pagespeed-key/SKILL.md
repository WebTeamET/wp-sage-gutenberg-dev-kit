---
name: pagespeed-key
description: 'Add, check or remove the optional PageSpeed API key for wp-sage-gutenberg-dev-kit speed checks. Use ONLY when the user asks to add/save, check, or remove/delete their PageSpeed (API) key, or runs /wp-sage-gutenberg-dev-kit:pagespeed-key.'
---

# PageSpeed API key — add / check / remove (optional)

Goal: done in **under a minute**, with **no file paths, no docs, no settings** for the user. Short, friendly replies.

`K="${CLAUDE_PLUGIN_ROOT}/skills/speed-optimization/scripts/set-psi-key.sh"`

## Remove ("remove / delete my key", or argument `remove`)
Run `bash "$K" --remove` → reply: "Done — your PageSpeed key is removed."

## Check ("is my key saved?", or argument `status`)
Run `bash "$K" --status` → repeat its one line.

## Add (anything else)

1. Run `bash "$K"`. It reads the key from the clipboard, checks it with Google, saves it privately, clears the clipboard.
   - **exit 0** → reply: "Saved ✓ Your PageSpeed key is ready." (plus the masked key it printed). Done.
   - **exit 1** → repeat its one-line reason in plain words (e.g. "the PageSpeed API isn't switched on yet — click
     *Enable* on the page I opened, then say *done*"). If it is a Google Cloud setting, open that page (step 2).
   - **exit 3** (nothing copied) → step 2.
2. Open Google Cloud in the browser for them — macOS `open`, Linux `xdg-open`, Windows `start ""`:
   `https://console.cloud.google.com/apis/library/pagespeedonline.googleapis.com`
   Then send exactly this (nothing longer):

   > I opened Google Cloud for you. It's **free — no credit card, no billing.**
   > 1. Click **Enable** (if asked to create a project first, any name is fine).
   > 2. Go to **Credentials → Create credentials → API key**, then **copy** the key.
   > 3. Come back and say **done**.

   For step 2 you may also open `https://console.cloud.google.com/apis/credentials`.
3. When they say done → run `bash "$K"` again (step 1). If it's still not copied, one line: "I don't see a key copied
   yet — click the copy icon next to the key, then say done." Max 3 tries, then: "No problem — speed checks work
   without a key. We can add it any time."

## Safety rules
- **Never** ask the user to type or paste the key into the chat. Never read, `cat` or print the key file; only show the
  masked form (`AIza…1a2B`) the script prints.
- If they paste a key into the chat anyway: don't repeat it or save it. Say: "Please don't share keys in chat — chat is
  stored. In Google Cloud → Credentials, delete that key, create a new one, copy it, and say done." (Then step 3.)
- No key wanted? Fine — speed-optimize works without one.
