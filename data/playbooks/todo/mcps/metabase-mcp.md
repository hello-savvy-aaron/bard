---
source_incident: ""
source_title: "Metabase MCP Server Setup"
generated: 2026-03-28
last_updated: 2026-03-28
confluence_page_id: "6122307623"
---

# Metabase MCP Setup

---

## Is this playbook for you?

This playbook is for setting up the Metabase MCP server so an AI agent can query dashboards, cards, databases, and collections directly from your Metabase instance.

You might be here because:

- You want to connect Claude Code, OpenCode, or Claude Desktop to your team's Metabase instance
- You need an AI agent to run SQL queries, inspect dashboards, or pull analytics without manual copy-pasting
- You're onboarding onto a project that already uses the Metabase MCP and need to configure your local environment

> 💡 **Key info:** You need a **Metabase API key** (or username/password) and the **Metabase instance URL** before you start. Ask your Metabase admin if you don't have these.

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

- [ ] **Node.js 20.19.0+** installed (`node --version`)
- [ ] **npm 8.0.0+** installed (`npm --version`)
- [ ] **Metabase instance URL** (e.g. `https://metabase.yourcompany.com`)
- [ ] **Metabase API key** — generate one in Metabase under **Admin → Settings → Authentication → API Keys**

> 📝 **Note:** API key authentication is preferred. Username/password authentication is supported as a fallback but is less secure for automated tooling.

---

## The MCP package

The Metabase MCP server is published as an npm package:

```
@cognitionai/metabase-mcp-server
```

- **Repository**: https://github.com/CognitionAI/metabase-mcp-server
- **npm**: https://www.npmjs.com/package/@cognitionai/metabase-mcp-server
- **License**: MIT
- **81+ tools** covering dashboards, cards, databases, tables, collections, search, and more

You do **not** need to install it globally. All three clients below use `npx` to fetch and run it on demand.

### Tool loading flags

The server supports flags to control how many tools are exposed:

| Flag | Description |
|---|---|
| *(no flag)* / `--essential` | Load only essential tools (default — recommended) |
| `--all` | Load all 81+ tools |
| `--read` | Load only read-only tools |
| `--write` | Load only write/mutation tools |

> ⚠️ **Warning:** Loading all 81+ tools adds significant context to every request. Start with `--essential` or `--read` and add `--all` only if you need write operations.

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
claude mcp add metabase \
  -e METABASE_URL=https://your-metabase-instance.com \
  -e METABASE_API_KEY=your_metabase_api_key \
  -- npx -y @cognitionai/metabase-mcp-server
```

To add it at user scope (available in every project):

```bash
claude mcp add --scope user metabase \
  -e METABASE_URL=https://your-metabase-instance.com \
  -e METABASE_API_KEY=your_metabase_api_key \
  -- npx -y @cognitionai/metabase-mcp-server
```

### 🔧 Method 2: Configuration file (recommended for teams)

Create or edit `.mcp.json` in the project root:

```json
{
  "mcpServers": {
    "metabase": {
      "command": "npx",
      "args": ["-y", "@cognitionai/metabase-mcp-server"],
      "env": {
        "METABASE_URL": "https://your-metabase-instance.com",
        "METABASE_API_KEY": "your_metabase_api_key"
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
    "metabase": {
      "command": "npx",
      "args": ["-y", "@cognitionai/metabase-mcp-server"],
      "env": {
        "METABASE_URL": "${METABASE_URL}",
        "METABASE_API_KEY": "${METABASE_API_KEY}"
      }
    }
  }
}
```

Then export the variables in your shell before launching Claude Code:

```bash
export METABASE_URL=https://your-metabase-instance.com
export METABASE_API_KEY=your_metabase_api_key
```

### Verify in Claude Code

Run `/mcp` inside Claude Code. You should see `metabase` listed as a connected server.

Test with a simple prompt:

```
List all Metabase dashboards
```

If it returns real dashboard data, the setup is working.

---

## 2️⃣ Setup: OpenCode

OpenCode reads MCP configuration from `opencode.json` (or `opencode.jsonc`) in the project root.

### 🔧 Method 1: Configuration file

Create or edit `opencode.json`:

```jsonc
{
  "$schema": "https://opencode.ai/config.json",
  "mcp": {
    "metabase": {
      "type": "local",
      "command": ["npx", "-y", "@cognitionai/metabase-mcp-server"],
      "enabled": true,
      "environment": {
        "METABASE_URL": "https://your-metabase-instance.com",
        "METABASE_API_KEY": "your_metabase_api_key"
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
    "metabase": {
      "type": "local",
      "command": ["npx", "-y", "@cognitionai/metabase-mcp-server"],
      "enabled": true,
      "environment": {
        "METABASE_URL": "{env:METABASE_URL}",
        "METABASE_API_KEY": "{env:METABASE_API_KEY}"
      }
    }
  }
}
```

> ⚠️ **Warning:** OpenCode uses `{env:VAR_NAME}` syntax for environment variable references — not `${VAR_NAME}`. This is different from Claude Code.

### 🔧 Method 2: With --read or --all flags

To load only read-only tools:

```jsonc
{
  "$schema": "https://opencode.ai/config.json",
  "mcp": {
    "metabase": {
      "type": "local",
      "command": ["npx", "-y", "@cognitionai/metabase-mcp-server", "--read"],
      "enabled": true,
      "environment": {
        "METABASE_URL": "{env:METABASE_URL}",
        "METABASE_API_KEY": "{env:METABASE_API_KEY}"
      }
    }
  }
}
```

### Disable globally, enable per agent (optional)

If the Metabase tools add too much context, disable them globally and enable only for specific agents:

```jsonc
{
  "$schema": "https://opencode.ai/config.json",
  "mcp": {
    "metabase": {
      "type": "local",
      "command": ["npx", "-y", "@cognitionai/metabase-mcp-server"],
      "enabled": true,
      "environment": {
        "METABASE_URL": "{env:METABASE_URL}",
        "METABASE_API_KEY": "{env:METABASE_API_KEY}"
      }
    }
  },
  "tools": {
    "metabase_*": false
  },
  "agent": {
    "analytics": {
      "tools": {
        "metabase_*": true
      }
    }
  }
}
```

### Verify in OpenCode

Launch OpenCode and test with a prompt:

```
List all Metabase dashboards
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

Open the config file and add the `metabase` server under `mcpServers`:

```json
{
  "mcpServers": {
    "metabase": {
      "command": "npx",
      "args": ["-y", "@cognitionai/metabase-mcp-server"],
      "env": {
        "METABASE_URL": "https://your-metabase-instance.com",
        "METABASE_API_KEY": "your_metabase_api_key"
      }
    }
  }
}
```

> 📝 **Note:** If you already have other MCP servers configured, add `metabase` as a new key inside the existing `mcpServers` object — don't overwrite the entire file.

### 🔧 Method 2: Load all tools

To load all tools instead of just essentials:

```json
{
  "mcpServers": {
    "metabase": {
      "command": "npx",
      "args": ["-y", "@cognitionai/metabase-mcp-server", "--all"],
      "env": {
        "METABASE_URL": "https://your-metabase-instance.com",
        "METABASE_API_KEY": "your_metabase_api_key"
      }
    }
  }
}
```

### Restart Claude Desktop

After saving the config file, **fully quit and relaunch Claude Desktop**. The MCP server will not load until you restart.

### Verify in Claude Desktop

Open a new conversation and ask:

```
List all Metabase dashboards
```

If you see real dashboard names from your Metabase instance, the connection is working.

---

## 4️⃣ Troubleshooting

### Server not connecting

1. Run `npx -y @cognitionai/metabase-mcp-server` directly in your terminal to confirm the package runs
2. Verify `METABASE_URL` is reachable: `curl -s https://your-metabase-instance.com/api/health`
3. Confirm your API key is valid: `curl -H "X-Api-Key: your_key" https://your-metabase-instance.com/api/card`
4. Check that Node.js 20.19.0+ is installed: `node --version`

### Authentication errors

- **"Unauthorized" or 401 responses** — regenerate the API key in Metabase Admin → Settings → Authentication → API Keys
- **Username/password fallback** — if you can't use API keys, set `METABASE_USERNAME` and `METABASE_PASSWORD` instead of `METABASE_API_KEY`

### Tools not appearing

- Restart the client (Claude Code, OpenCode, or Claude Desktop) after changing config
- In Claude Code, run `/mcp` to verify the server is listed
- Check for JSON syntax errors in your config file

### Too many tools / context overflow

- Switch from `--all` to the default `--essential` flag
- Use `--read` if you only need to query data, not create or modify it

### Windows-specific issues

Wrap the `npx` command so it runs inside `cmd`:

```json
{
  "mcpServers": {
    "metabase": {
      "command": "cmd",
      "args": ["/c", "npx", "-y", "@cognitionai/metabase-mcp-server"],
      "env": {
        "METABASE_URL": "https://your-metabase-instance.com",
        "METABASE_API_KEY": "your_metabase_api_key"
      }
    }
  }
}
```

---

## Reference

> See the consolidated reference index: [IC Prerequisites](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6122405889/IC+Prerequisites)
