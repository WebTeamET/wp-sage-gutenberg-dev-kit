<div align="center">

# 🧰 WP Sage Gutenberg Dev Kit

**A Claude Code plugin for Sage 11 WordPress themes**<br>
Blocks that edit like the frontend · Secure PHP by default · PageSpeed tools

![Version](https://img.shields.io/badge/version-2.0.0-e6261f?style=flat-square)
![Setup time](https://img.shields.io/badge/setup-3%20minutes-00a05a?style=flat-square)
![Works in](https://img.shields.io/badge/works%20in-Claude%20Code-0a5cff?style=flat-square)

</div>

---

## 🚇 Your setup route

```mermaid
flowchart LR
    A([1 · Install]) --> B([2 · Check]) --> C([3 · Use]) --> D([4 · Update])
    C -. optional .-> K([+ PageSpeed key])
    classDef main fill:#e6261f,stroke:#e6261f,color:#ffffff
    classDef opt fill:#0a5cff,stroke:#0a5cff,color:#ffffff
    class A,B,C,D main
    class K opt
```

> [!NOTE]
> **Before you start — a quick one-time setup**
>
> This toolkit lives in a private GitHub repo, so your computer just needs to sign in to GitHub once.
> After that, installing and updating happen on their own.
>
> 1. Make sure [Claude Code](https://claude.com/claude-code) is installed.
> 2. Check that you can open this repo on GitHub. If you can't, just ask a WebTeamET admin to add you.
> 3. Sign in to GitHub from your computer. Paste this into **Terminal**:
>    ```bash
>    brew install gh && gh auth login && gh auth setup-git
>    ```
>    This adds GitHub's small helper tool, opens your browser so you can sign in, and remembers the sign-in
>    so updates can download quietly in the background.
>
>    On Windows, install [GitHub CLI](https://cli.github.com), then run `gh auth login` and `gh auth setup-git`.
>
> Prefer not to use Terminal? That's completely fine. You can install with GitHub Desktop instead (see step 1).

---

## 1️⃣ Install

> [!WARNING]
> **Had an older Sage toolkit?** (`sage-wp-toolkit`, `sage-gutenberg-block-wp-toolkit`, or `wordpress-sage-toolkit`)
> Remove it first, or both will load and clash. Paste this into **Terminal** — “not found” messages are fine:
>
> ```bash
> claude plugin uninstall sage-wp-toolkit@wordpress-sage-toolkit --scope user; claude plugin marketplace remove wordpress-sage-toolkit
> claude plugin uninstall sage-wp-toolkit@sage-wp-toolkit-local --scope user; claude plugin marketplace remove sage-wp-toolkit-local
> claude plugin uninstall sage-wp-toolkit@sage-gutenberg-block-wp-toolkit --scope user; claude plugin marketplace remove sage-gutenberg-block-wp-toolkit
> ```

Open Claude Code (any folder) and run these two commands, one after the other — use the copy button on each box:

```
/plugin marketplace add https://github.com/WebTeamET/wp-sage-gutenberg-dev-kit.git
```

```
/plugin install wp-sage-gutenberg-dev-kit@wp-sage-gutenberg-dev-kit
```

That installs everything — block tools, security rules, speed tools and the Figma connection — for every project on
your computer.

<details>
<summary><b>Got “Authentication failed” / “Repository not found”?</b> Click here.</summary>

<br>

This usually means your computer isn't signed in to GitHub yet (see *Before you start*), or your account hasn't been
given access yet. No problem — you can install with GitHub Desktop instead:

1. In [GitHub Desktop](https://desktop.github.com): **File → Clone Repository** → pick `WebTeamET/wp-sage-gutenberg-dev-kit` → save it in **Documents**.
2. Run the same two commands, with the folder instead of the GitHub address:

```
/plugin marketplace add ~/Documents/wp-sage-gutenberg-dev-kit
```

```
/plugin install wp-sage-gutenberg-dev-kit@wp-sage-gutenberg-dev-kit
```

Windows: use the full path, e.g. `C:\Users\you\Documents\wp-sage-gutenberg-dev-kit`. Don't move the folder later.

</details>

---

## 2️⃣ Check

Restart Claude Code and type:

```
/wp-sage-gutenberg-dev-kit:
```

If the toolkit's commands pop up, you're installed. ✅

**Last thing — turn on auto-updates (one time, 10 seconds):** type `/plugin` → **Marketplaces** →
**wp-sage-gutenberg-dev-kit** → turn on **auto-update**. From now on Claude Code fetches new versions by itself.

> [!TIP]
> **Building blocks from Figma?** Run `/mcp` → choose **figma** → sign in with your own Figma account. One time only.

---

## 3️⃣ Use

Start Claude Code **inside your Sage theme folder** and work as usual. The block, security and front-end rules switch
on by themselves.

| Type this | To |
|---|---|
| `/wp-sage-gutenberg-dev-kit:make-acorn-block` | Build a block from HTML you paste |
| `/wp-sage-gutenberg-dev-kit:figma-to-block` | Build a block from a Figma link |
| `/wp-sage-gutenberg-dev-kit:add-branding-section` | Add a section to **Appearance → Branding** |
| `/wp-sage-gutenberg-dev-kit:speed-optimize` | Make the site faster without changing its look or features |

> [!NOTE]
> Speed tools stay asleep — zero tokens — until you ask for speed work.

---

## ➕ Optional: PageSpeed key

Not needed. Speed checks work without it — a key only gives you your own daily PageSpeed limit.
**Free, no credit card.**

| Say to Claude | What happens |
|---|---|
| **“add my PageSpeed key”** | Claude opens Google Cloud and guides you in 3 short steps, then saves it privately |
| **“remove my PageSpeed key”** | Deleted |

The key is never shown, and it's deleted automatically when you log out of Claude Code.

> [!WARNING]
> Never paste a key into the chat. If it happens, delete that key in Google Cloud and make a new one.

---

## 4️⃣ Update

**With auto-update on (step 2): nothing to do.** When a new version is out, Claude Code updates at start-up and tells you:

> Plugin updated: wp-sage-gutenberg-dev-kit · Run `/reload-plugins` to apply

Type `/reload-plugins` (or just restart). Done.

<details>
<summary>Auto-update off, or installed with GitHub Desktop?</summary>

<br>

Run this, then restart Claude Code:

```
/plugin marketplace update wp-sage-gutenberg-dev-kit
```

Installed with GitHub Desktop? Click **Pull origin** there first.

</details>

---

## 🛟 Something not working?

<details>
<summary>The <code>/wp-sage-gutenberg-dev-kit:</code> commands don't appear</summary>
<br>Restart Claude Code. Still missing? Run <code>/plugin</code> and make sure <b>wp-sage-gutenberg-dev-kit</b> is enabled.
</details>

<details>
<summary>“Authentication failed” or “Repository not found”</summary>
<br>Your computer probably isn't signed in to GitHub yet. Follow the one-time sign-in in <i>Before you start</i>, or use the GitHub Desktop option under step 1.
</details>

<details>
<summary>I can't see this repo on GitHub</summary>
<br>Your account may not have access yet. Just ask a WebTeamET admin to add you (Read access is enough).
</details>

<details>
<summary>Figma says “not connected”</summary>
<br>Run <code>/mcp</code> → <b>figma</b> → sign in.
</details>

<details>
<summary>Speed check says “quota exceeded”</summary>
<br>Normal — Google's free shared limit ran out. Claude offers the next step itself. Optional: say “add my PageSpeed key”.
</details>

<details>
<summary>“bash: command not found” on Windows</summary>
<br>Install <a href="https://git-scm.com/download/win">Git for Windows</a> (it includes Git Bash) and restart Claude Code.
</details>

---

<div align="center">

📖 **Need every detail?** → [Full documentation](DOCUMENTATION.md) · [Changelog](CHANGELOG.md)

</div>
