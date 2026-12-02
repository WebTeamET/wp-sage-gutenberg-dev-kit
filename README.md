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

> [!IMPORTANT]
> **Before you start:** [Claude Code](https://claude.com/claude-code) is installed, and your GitHub account can see
> this repo. No access? Ask a WebTeamET admin.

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
/plugin marketplace add WebTeamET/wp-sage-gutenberg-dev-kit
```

```
/plugin install wp-sage-gutenberg-dev-kit@wp-sage-gutenberg-dev-kit
```

That installs everything — block tools, security rules, speed tools and the Figma connection — for every project on
your computer.

<details>
<summary><b>Got “Authentication failed”?</b> Click here.</summary>

<br>

Your computer isn't signed in to GitHub yet. Use GitHub Desktop instead:

1. In [GitHub Desktop](https://desktop.github.com): **File → Clone Repository** → pick `WebTeamET/wp-sage-gutenberg-dev-kit` → save it in **Documents**.
2. Run the same two commands, with the folder instead of the GitHub name:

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

If the toolkit's commands pop up, you're done. ✅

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

When the team ships a new version, run this, then restart Claude Code:

```
/plugin marketplace update wp-sage-gutenberg-dev-kit
```

Installed with GitHub Desktop? Click **Pull origin** there first.

---

## 🛟 Something not working?

<details>
<summary>The <code>/wp-sage-gutenberg-dev-kit:</code> commands don't appear</summary>
<br>Restart Claude Code. Still missing? Run <code>/plugin</code> and make sure <b>wp-sage-gutenberg-dev-kit</b> is enabled.
</details>

<details>
<summary>“Authentication failed”</summary>
<br>Use the GitHub Desktop way under step 1 (click “Got Authentication failed?”).
</details>

<details>
<summary>I can't see this repo in GitHub</summary>
<br>Your account has no access yet — ask a WebTeamET admin.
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
