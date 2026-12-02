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
> **All you need is [Claude Code](https://claude.com/claude-code).** This repo is public, so there's no GitHub account,
> sign-in or access request needed. Just follow the steps below.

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
<summary><b>Installed it earlier from a GitHub Desktop folder?</b> Click here.</summary>

<br>

That still works, but it won't update by itself. To get auto-updates, switch to the normal install — it only takes a
minute. Paste this into **Terminal**:

```bash
claude plugin uninstall wp-sage-gutenberg-dev-kit@wp-sage-gutenberg-dev-kit --scope user; claude plugin marketplace remove wp-sage-gutenberg-dev-kit
```

Then run the two commands above. Afterwards you can delete the old folder if you like.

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
<summary>Auto-update turned off?</summary>

<br>

Run this, then restart Claude Code:

```
/plugin marketplace update wp-sage-gutenberg-dev-kit
```

</details>

---

## 🛟 Something not working?

<details>
<summary>The <code>/wp-sage-gutenberg-dev-kit:</code> commands don't appear</summary>
<br>Restart Claude Code. Still missing? Run <code>/plugin</code> and make sure <b>wp-sage-gutenberg-dev-kit</b> is enabled.
</details>

<details>
<summary>The install says it couldn't download the toolkit</summary>
<br>Check that you're online, then copy the command again with the copy button so the address is exact. That fixes it almost every time.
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
