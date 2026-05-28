---
source_incident: ""
source_title: "Coralogix MCP Server Setup"
generated: 2026-03-28
last_updated: 2026-03-28
confluence_page_id: "6122471425"
---

# Coralogix MCP Setup

---

## Is this playbook for you?

This playbook is for setting up the Coralogix MCP server so an AI agent can query logs, traces, metrics, alerts, and incidents directly from your Coralogix instance.

You might be here because:

- You want to connect Claude Code, OpenCode, or Claude Desktop to G2's Coralogix instance
- You need an AI agent to search logs, investigate alerts, or query metrics without copy-pasting into the UI
- You're onboarding onto a project that already uses the Coralogix MCP and need to configure your local environment

> 💡 **Key info:** You need a **Coralogix API key** and your **team's Coralogix region endpoint** before you start. Ask in `#platform` if you don't have these.

---

## Quick Reference

| Client | Config Location | Transport |
|---|---|---|
| Claude Code (project) | `.mcp.json` in project root | stdio |
| Claude Code (user) | `~/.claude.json` | stdio |
| OpenCode | `opencode.json` in project root | local (stdio) |
| Claude Desktop | `~/Library/Application Support/Claude/claude_desktop_config.json` (macOS) | stdio |

---

## Prerequisites

Before starting, confirm you have the following:

- [ ] **Node.js 18+** installed (`node --version`)
- [ ] **npm 8+** installed (`npm --version`)
- [ ] **Coralogix API key** — generate one in Coralogix under **Settings → API Keys → Alerts, Rules and Tags API Key**
- [ ] **Coralogix endpoint** — G2 uses the US region: `https://ng-api-http.coralogix.us`

> 📝 **Note:** The API key used for the MCP server needs read access to logs, metrics, alerts, and incidents. A scoped read-only key is preferred over a full-access key.

---

## The MCP package

The Coralogix MCP server is a built-in MCP provided by Coralogix directly through their tooling:

```
@coralogix/mcp-server
```

- **Repository**: https://github.com/coralogix/coralogix-mcp-server
- **Transport**: stdio
- **Auth**: API key via environment variable

You do **not** need to install it globally. All three clients below use `npx` to fetch and run it on demand.

---

## 1️⃣ Setup: Claude Code

Claude Code reads MCP configuration from a JSON file. There are two scopes:

| Scope | File | When to use |
|---|---|---|
| **Project** | `.mcp.json` in the project root | Shared across the team via git |
| **User** | `~/.claude.json` | Personal — applies to every project |

### 🔧 Method 1: CLI command (quickest)

Run this from your project directory:

```bash
claude mcp add coralogix \
  -e CORALOGIX_API_KEY=your_api_key_here \
  -e CORALOGIX_ENDPOINT=https://ng-api-http.coralogix.us \
  -- npx -y @coralogix/mcp-server
```

To add it at user scope (available in every project):

```bash
claude mcp add --scope user coralogix \
  -e CORALOGIX_API_KEY=your_api_key_here \
  -e CORALOGIX_ENDPOINT=https://ng-api-http.coralogix.us \
  -- npx -y @coralogix/mcp-server
```

### 🔧 Method 2: Configuration file (recommended for teams)

Create or edit `.mcp.json` in the project root:

```json
{
  "mcpServers": {
    "coralogix": {
      "command": "npx",
      "args": ["-y", "@coralogix/mcp-server"],
      "env": {
        "CORALOGIX_API_KEY": "your_api_key_here",
        "CORALOGIX_ENDPOINT": "https://ng-api-http.coralogix.us"
      }
    }
  }
}
```

> ⚠️ **Warning:** Do not commit real API keys to git. Use environment variable references or add `.mcp.json` to `.gitignore` if it contains secrets.

To use environment variables instead of hardcoded values:

```json
{
  "mcpServers": {
    "coralogix": {
      "command": "npx",
      "args": ["-y", "@coralogix/mcp-server"],
      "env": {
        "CORALOGIX_API_KEY": "${CORALOGIX_API_KEY}",
        "CORALOGIX_ENDPOINT": "${CORALOGIX_ENDPOINT}"
      }
    }
  }
}
```

Then export the variables in your shell before launching Claude Code:

```bash
export CORALOGIX_API_KEY=your_api_key_here
export CORALOGIX_ENDPOINT=https://ng-api-http.coralogix.us
```

### Verify in Claude Code

Run `/mcp` inside Claude Code. You should see `coralogix` listed as a connected server.

Test with a simple prompt:

```
Show me recent error logs from the last 15 minutes
```

If it returns real log data, the setup is working.

---

## 2️⃣ Setup: OpenCode

OpenCode reads MCP configuration from `opencode.json` (or `opencode.jsonc`) in the project root.

### 🔧 Method 1: Configuration file

Create or edit `opencode.json`:

```jsonc
{
  "$schema": "https://opencode.ai/config.json",
  "mcp": {
    "coralogix": {
      "type": "local",
      "command": ["npx", "-y", "@coralogix/mcp-server"],
      "enabled": true,
      "environment": {
        "CORALOGIX_API_KEY": "your_api_key_here",
        "CORALOGIX_ENDPOINT": "https://ng-api-http.coralogix.us"
      }
    }
  }
}
```

> 📝 **Note:** OpenCode uses `"type": "local"` and `"command"` as an array — this is different from Claude Code's format. The `"environment"` key replaces Claude Code's `"env"`.

To reference environment variables instead of hardcoding secrets:

```jsonc
{
  "$schema": "https://opencode.ai/config.json",
  "mcp": {
    "coralogix": {
      "type": "local",
      "command": ["npx", "-y", "@coralogix/mcp-server"],
      "enabled": true,
      "environment": {
        "CORALOGIX_API_KEY": "{env:CORALOGIX_API_KEY}",
        "CORALOGIX_ENDPOINT": "{env:CORALOGIX_ENDPOINT}"
      }
    }
  }
}
```

> ⚠️ **Warning:** OpenCode uses `{env:VAR_NAME}` syntax for environment variable references — not `${VAR_NAME}`. This is different from Claude Code.

### Verify in OpenCode

Launch OpenCode and test with a prompt:

```
Show me recent error logs from the last 15 minutes
```

---

## 3️⃣ Setup: Claude Desktop

Claude Desktop reads MCP configuration from a JSON file on disk.

### Config file location

| OS | Path |
|---|---|
| macOS | `~/Library/Application Support/Claude/claude_desktop_config.json` |
| Windows | `%APPDATA%\Claude\claude_desktop_config.json` |

### 🔧 Method 1: Standard configuration

Open the config file and add the `coralogix` server under `mcpServers`:

```json
{
  "mcpServers": {
    "coralogix": {
      "command": "npx",
      "args": ["-y", "@coralogix/mcp-server"],
      "env": {
        "CORALOGIX_API_KEY": "your_api_key_here",
        "CORALOGIX_ENDPOINT": "https://ng-api-http.coralogix.us"
      }
    }
  }
}
```

> 📝 **Note:** If you already have other MCP servers configured, add `coralogix` as a new key inside the existing `mcpServers` object — don't overwrite the entire file.

### Restart Claude Desktop

After saving the config file, **fully quit and relaunch Claude Desktop**. The MCP server will not load until you restart.

### Verify in Claude Desktop

Open a new conversation and ask:

```
Show me recent error logs from the last 15 minutes
```

If you see real log data from your Coralogix instance, the connection is working.

---

## 4️⃣ Troubleshooting

### Server not connecting

1. Run `npx -y @coralogix/mcp-server` directly in your terminal to confirm the package runs
2. Verify `CORALOGIX_ENDPOINT` is reachable: `curl -s https://ng-api-http.coralogix.us`
3. Confirm your API key is valid by checking the Coralogix UI under **Settings → API Keys**
4. Check that Node.js 18+ is installed: `node --version`

### Authentication errors (401 / Forbidden)

- Regenerate the API key in Coralogix under **Settings → API Keys → Alerts, Rules and Tags API Key**
- Confirm you are using the correct key type — the MCP server requires a read-enabled API key, not an ingest/send key
- Verify the endpoint matches your region (`coralogix.us` for US, `coralogix.com` for EU)

### Tools not appearing

- Restart the client (Claude Code, OpenCode, or Claude Desktop) after changing config
- In Claude Code, run `/mcp` to verify the server is listed
- Check for JSON syntax errors in your config file

### Windows-specific issues

Wrap the `npx` command so it runs inside `cmd`:

```json
{
  "mcpServers": {
    "coralogix": {
      "command": "cmd",
      "args": ["/c", "npx", "-y", "@coralogix/mcp-server"],
      "env": {
        "CORALOGIX_API_KEY": "your_api_key_here",
        "CORALOGIX_ENDPOINT": "https://ng-api-http.coralogix.us"
      }
    }
  }
}
```

---

## Reference

> See the consolidated reference index: [IC Prerequisites](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6122405889/IC+Prerequisites)
