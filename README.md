# WordPress Sage Toolkit

A Claude Code plugin for **Sage 11 WordPress themes**. Once installed, Claude builds Gutenberg blocks that edit like
the frontend, writes secure PHP, and scans for supply-chain malware before every build — automatically.

**Version 1.4.0** · 📖 **[Full documentation & how to use →](DOCUMENTATION.md)**

---

## Before you start

- [Claude Code](https://claude.com/claude-code) installed
- Access to this private repo — ask a WebTeamET admin to add your GitHub account

## Install — 2 commands

Open Claude Code and run these two commands, one after the other:

```
/plugin marketplace add WebTeamET/wordpress-sage-toolkit
```

```
/plugin install sage-wp-toolkit@wordpress-sage-toolkit
```

Restart Claude Code, then type `/sage-wp-toolkit:`. If the `sage-wp-toolkit` commands appear, you're done. ✅

> Using `figma-to-block`? Run `/mcp` → **figma** → sign in (one time).
>
> Got `Authentication failed`? Your computer isn't signed in to GitHub yet — use the
> [GitHub Desktop install](DOCUMENTATION.md#32-install-with-github-desktop-if-the-2-commands-fail) instead.

## Use it

Open Claude Code in your Sage theme folder and work as usual — the rules switch on by themselves.

| Command | What it does |
|---|---|
| `/sage-wp-toolkit:make-acorn-block` | Build a block from HTML you paste |
| `/sage-wp-toolkit:figma-to-block` | Build a block from a Figma link |
| `/sage-wp-toolkit:add-branding-section` | Add a section to Appearance → Branding |
| `/sage-wp-toolkit:speed-optimize` | Make the site faster (PageSpeed) without changing how it looks or works |
| `/sage-wp-toolkit:pagespeed-key` | *Optional:* save a free PageSpeed API key — copy it, then run this |

## Update

In Claude Code run `/plugin marketplace update wordpress-sage-toolkit`, then restart Claude Code.

---

**Need more?** Project setup, examples for each command, the security scan, troubleshooting, uninstall and
maintainer notes are all in **[DOCUMENTATION.md](DOCUMENTATION.md)**.
