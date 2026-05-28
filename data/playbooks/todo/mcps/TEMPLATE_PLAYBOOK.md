---
source_incident: ""
source_title: ""
generated: YYYY-MM-DD
last_updated: YYYY-MM-DD
---

# [Tool Name] MCP Setup

---

## Is this playbook for you?

This playbook is for [one sentence: what tool, what the MCP server enables].

You might be here because:

- You want to connect Claude Code, OpenCode, or Claude Desktop to [Tool]
- You need an AI agent to [primary use case] without manual copy-pasting
- You're onboarding onto a project that already uses the [Tool] MCP and need to configure your local environment

> 💡 **Key info:** [The single most important thing to have ready — e.g., an API key, an instance URL, a specific role/permission.]

---

## Quick Reference

| Client | Config Location | Transport |
|---|---|---|
| Claude Code (project) | `.mcp.json` in project root | [stdio / http] |
| Claude Code (user) | `~/.claude.json` | [stdio / http] |
| OpenCode | `opencode.json` in project root | [local / remote] |
| Claude Desktop | `~/Library/Application Support/Claude/claude_desktop_config.json` (macOS) | [stdio / http] |

---

## Prerequisites

Before starting, confirm you have the following:

- [ ] [Dependency 1 — e.g., Node.js version] installed (`[check command]`)
- [ ] [Dependency 2 — e.g., API key or credentials]
- [ ] [Dependency 3 — e.g., instance URL or account access]

> ⚠️ **Compliance note:** [Include if there are FedRAMP, HIPAA, or data residency restrictions. Remove this callout if not applicable.]

---

## The MCP server

[One paragraph: what the server is, where it comes from, how clients run it.]

> *(For local/stdio servers — npm package details)*

```
[package-name]
```

- **Repository**: [URL]
- **Transport**: [stdio / http]
- **Auth**: [API key / OAuth / username+password / none]

> *(For remote/http servers — endpoint and auth model)*

- **Endpoint**: `[https://...]`
- **Transport**: HTTP
- **Auth**: [API key header / OAuth browser flow]

> *(Remove whichever block doesn't apply.)*

---

## 1️⃣ Setup: Claude Code

[One sentence describing Claude Code's config model for this server.]

### 🔧 Method 1: [Name — e.g., CLI command (quickest)]

[Steps.]

```bash
[command]
```

### 🔧 Method 2: [Name — e.g., Configuration file]

[Steps.]

```json
{
  "mcpServers": {
    "[server-name]": {
      [config]
    }
  }
}
```

### Verify

[How to confirm the server is connected — e.g., `/mcp` inside Claude Code, test prompt.]

---

## 2️⃣ Setup: OpenCode

[One sentence describing OpenCode's config model for this server.]

### 🔧 Method 1: [Name]

[Steps.]

```jsonc
{
  "$schema": "https://opencode.ai/config.json",
  "mcp": {
    "[server-name]": {
      [config]
    }
  }
}
```

### Verify

[How to confirm the server is connected — e.g., launch OpenCode and run a test prompt.]

---

## 3️⃣ Setup: Claude Desktop

Claude Desktop reads MCP configuration from a JSON file on disk.

### Config file location

| OS | Path |
|---|---|
| macOS | `~/Library/Application Support/Claude/claude_desktop_config.json` |
| Windows | `%APPDATA%\Claude\claude_desktop_config.json` |

### 🔧 Method 1: [Name]

[Steps.]

```json
{
  "mcpServers": {
    "[server-name]": {
      [config]
    }
  }
}
```

### Restart Claude Desktop

After saving the config file, **fully quit and relaunch Claude Desktop**. The MCP server will not load until you restart.

### Verify

[How to confirm the server is connected — e.g., look for hammer icon, test prompt.]

---

## 4️⃣ Troubleshooting

### [Symptom 1]

[Fix steps.]

### [Symptom 2]

[Fix steps.]

### [Symptom 3]

[Fix steps.]

---

## Reference

| Item | Value |
|---|---|
| [Resource name] | [URL or value] |
| Transport | [stdio / http] |
| Auth methods | [API key / OAuth] |
| Claude Code MCP docs | https://docs.anthropic.com/en/docs/claude-code/mcp |
| OpenCode MCP docs | https://opencode.ai/docs/mcp-servers/ |
| Claude Desktop MCP docs | https://modelcontextprotocol.io/quickstart/user |
| Related playbooks | [Link] |
