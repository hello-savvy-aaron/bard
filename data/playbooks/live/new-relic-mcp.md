---
source_incident: ""
source_title: "New Relic MCP Server Setup"
generated: 2026-03-28
last_updated: 2026-03-28
confluence_page_id: "6041862150"
---

# New Relic MCP Setup

---

## Is this playbook for you?

This playbook is for connecting your AI development tools to New Relic's official MCP server so you can query metrics, investigate alerts, run NRQL, and analyze performance through natural language.

You might be here because:

- You want to connect Claude Code, OpenCode, or Claude Desktop to G2's New Relic instance
- You need an AI agent to query APM data, investigate errors, or run NRQL without copy-pasting into the UI
- You're onboarding onto a project that already uses the New Relic MCP and need to configure your local environment

> 💡 **Key info:** You need a **New Relic User API key** (format: `NRAK-...`) and must **enable the MCP preview** in the New Relic UI before the server will work.

---

## Quick Reference

| Client | Config Location | Transport |
|---|---|---|
| Claude Code (project) | `.mcp.json` in project root | http (remote) |
| Claude Code (user) | `~/.claude.json` | http (remote) |
| OpenCode | `opencode.json` in project root | remote (http) |
| Claude Desktop | `~/Library/Application Support/Claude/claude_desktop_config.json` (macOS) | http via `mcp-remote` proxy |

> ⚠️ **Compliance note:** Do not use the New Relic MCP server if your accounts or data fall under FedRAMP or HIPAA compliance requirements.

> 📝 **Channel:** Questions or issues? Drop a message in `#reliabili-bytes` — the SRE team is happy to help.

---

## 1️⃣ Prerequisites

Before starting, confirm you have the following:

- An active New Relic account with access to G2's organization
- Your New Relic account is in the **US region** (all examples below use the US endpoint)
- **Node.js** installed (required by Claude Desktop for the `mcp-remote` proxy)
- Your preferred MCP client installed (see client-specific sections below)

---

## 2️⃣ Creating Your New Relic API Key

> 🔑 **Key policy — no shared keys.** Every developer must create and use their own personal New Relic User API key. Do not share API keys or store them in shared repos/channels.

### Do I have access to create API keys?

Open New Relic, click your user avatar / profile menu in the bottom-left corner, and look for **"API Keys"** in the menu.

- **If you see it:** you're set — proceed to the steps below.
- **If the option does not appear:** your current role doesn't have permission to manage API keys.

**Can't see "API Keys"?** Open a request with IT/SecOps asking to be granted the ability to create User API keys in New Relic. Reference your team and use case (MCP server integration for observability tooling). Your group needs a role with the **Authentication Domain Manager** permission or equivalent.

### Steps to create a User key

1. Log in and visit [https://one.newrelic.com/admin-portal/api-keys/home](https://one.newrelic.com/admin-portal/api-keys/home)
2. Click **"Create a key"**
3. For Key type, select **User**
4. Give it a descriptive name, e.g. `MCP Server - [your name]`
5. Click **Save**
6. Copy the key (format: `NRAK-XXXXXXXXXXXXXXXXXXXXX`) — store it securely

> ⚠️ **Important:** Choose **"User"** key type — not "Ingest - License" or "Ingest - Browser". Ingest keys are for telemetry data ingestion. The MCP server requires a User key for API access.

### Key types at a glance

| Key Type | Purpose | Use for MCP? |
|---|---|---|
| User | Query APIs, NerdGraph, NRQL — personal identity | ✅ Yes |
| Ingest - License | Send telemetry data (APM, infra agents) | ❌ No |
| Ingest - Browser | Send browser monitoring data | ❌ No |

---

## 3️⃣ Enable the MCP Server Preview

The New Relic MCP server is currently in public preview. You need to opt in before your key will work with the MCP endpoint.

1. Go to the [Previews & Trials page](https://one.newrelic.com/admin-portal/previews)
2. Find and enable the **"New Relic AI MCP Server"** preview

---

## 4️⃣ Setup: Claude Desktop

Claude Desktop uses the `mcp-remote` npm package as a proxy to connect to the remote MCP server. This means you need Node.js installed for `npx` to work.

### 🔧 Method 1: API Key (recommended for simplicity)

Open the Claude Desktop config file:

- **macOS:** `~/Library/Application Support/Claude/claude_desktop_config.json`
- **Windows:** `%APPDATA%\Claude\claude_desktop_config.json`

Add the New Relic MCP server configuration.

**macOS:**

```json
{
  "mcpServers": {
    "newrelic": {
      "command": "npx",
      "args": [
        "-y",
        "mcp-remote",
        "https://mcp.newrelic.com/mcp/",
        "--transport",
        "http",
        "--header",
        "Api-Key: NRAK-YOUR-KEY-HERE"
      ]
    }
  }
}
```

**Windows:**

```json
{
  "mcpServers": {
    "newrelic": {
      "command": "C:\\PROGRA~1\\nodejs\\npx.cmd",
      "args": [
        "-y",
        "mcp-remote",
        "https://mcp.newrelic.com/mcp/",
        "--transport",
        "http",
        "--header",
        "Api-Key: NRAK-YOUR-KEY-HERE"
      ]
    }
  }
}
```

Replace `NRAK-YOUR-KEY-HERE` with your personal User API key, then restart Claude Desktop. On Windows, you may need to fully quit via Task Manager.

### 🔧 Method 2: OAuth

If you prefer not to store your API key in a config file, use OAuth for a browser-based login flow:

```json
{
  "mcpServers": {
    "newrelic": {
      "command": "npx",
      "args": ["mcp-remote", "https://mcp.newrelic.com/mcp/"]
    }
  }
}
```

After restarting Claude Desktop, it will prompt you to authenticate through the browser on first use.

### Verify in Claude Desktop

After restart, look for a hammer (🔨) icon in the Claude Desktop interface — this confirms MCP tools are available.

---

## 5️⃣ Setup: Claude Code

Claude Code supports both API key and OAuth authentication natively — no proxy needed.

### 🔧 Method 1: API Key (one-liner)

```bash
claude mcp add newrelic https://mcp.newrelic.com/mcp/ \
  --transport http \
  --header "Api-Key: NRAK-YOUR-KEY-HERE"
```

Verify it was added:

```bash
claude mcp list
```

Then start Claude Code:

```bash
claude
```

### 🔧 Method 2: Manual config (edit `~/.claude.json`)

```json
{
  "mcpServers": {
    "newrelic": {
      "type": "http",
      "url": "https://mcp.newrelic.com/mcp/",
      "headers": {
        "Api-Key": "NRAK-YOUR-KEY-HERE"
      }
    }
  }
}
```

### 🔧 Method 3: OAuth (recommended if you don't want keys in config)

```bash
claude mcp add newrelic --transport http https://mcp.newrelic.com/mcp/
```

Or add to `~/.claude.json`:

```json
{
  "mcpServers": {
    "newrelic": {
      "httpUrl": "https://mcp.newrelic.com/mcp/",
      "oauth": {
        "enabled": true,
        "clientId": "pUWGgnjsQ0bydqCbavTPpw==",
        "authorizationUrl": "https://login.newrelic.com/login",
        "tokenUrl": "https://mcp.newrelic.com/oauth2/token",
        "scopes": ["openid"]
      }
    }
  }
}
```

Then authenticate:

```bash
claude
/mcp          # select "newrelic", follow browser OAuth flow
```

### Verify in Claude Code

Run `claude mcp list` and confirm `newrelic` appears with a connected status.

---

## 6️⃣ Setup: OpenCode

OpenCode supports both remote and local MCP servers through its config file. The New Relic MCP server is a remote HTTP server.

### 🔧 Method 1: API Key

Add the server to your OpenCode config — either the global config at `~/.config/opencode/opencode.json` or a project-level `opencode.json` in your repo root:

```json
{
  "$schema": "https://opencode.ai/config.json",
  "mcp": {
    "newrelic": {
      "type": "remote",
      "url": "https://mcp.newrelic.com/mcp/",
      "headers": {
        "Api-Key": "NRAK-YOUR-KEY-HERE"
      },
      "enabled": true
    }
  }
}
```

Then start OpenCode:

```bash
opencode
```

### 🔧 Method 2: OAuth

OpenCode supports OAuth automatically for remote MCP servers. Configure without a key:

```json
{
  "$schema": "https://opencode.ai/config.json",
  "mcp": {
    "newrelic": {
      "type": "remote",
      "url": "https://mcp.newrelic.com/mcp/",
      "enabled": true
    }
  }
}
```

Then authenticate:

```bash
opencode mcp auth newrelic
```

This will open a browser window for the OAuth flow. Tokens are stored securely at `~/.local/share/opencode/mcp-auth.json`.

### 🔧 Method 3: CLI add command

```bash
opencode mcp add
```

Follow the interactive prompts — select "remote", enter the URL `https://mcp.newrelic.com/mcp/`, and provide your API key header when asked.

### Verify in OpenCode

In the OpenCode TUI, your MCP tools should appear alongside built-in tools. You can also check with `opencode mcp list`.

> 📝 **Note:** MCP tool definitions consume tokens from your context window. If you run many MCP servers simultaneously, consider disabling servers you're not actively using by setting `"enabled": false` in config.

---

## 7️⃣ Common Usage Patterns

Once connected, you can interact with New Relic using natural language. Here are patterns that are particularly useful for day-to-day SRE work at G2:

### Querying application performance

```
"Show me the average response time for the g2-web service over the last hour"
"What are the top 5 slowest transactions in production right now?"
"Compare error rates between the last deployment and the previous one"
```

### Investigating alerts and incidents

```
"Are there any open critical alerts right now?"
"Show me the alert history for the companies-service over the past 24 hours"
"What triggered the most recent PagerDuty incident?"
```

### Running NRQL queries

```
"Run this NRQL: SELECT average(duration) FROM Transaction WHERE appName = 'g2-web' SINCE 1 hour ago FACET request.uri"
"Query the error rate by service for the last 4 hours"
```

### Entity discovery

```
"List all APM applications in our account"
"Find all entities related to Sidekiq"
"What synthetic monitors do we have set up?"
```

### Deployment analysis

```
"Show me how the latest deploy affected error rates"
"What changed in the last deployment to the reviews-service?"
```

### Filtering available tools

The MCP server supports tag-based tool filtering via the `include-tags` header. Available tags include: `alerting`, `discovery`, `data-access`, and others. This is useful if you want to limit which tools are exposed to your AI client. See the [New Relic MCP tool reference](https://docs.newrelic.com/docs/agentic-ai/mcp-integration/mcp-integration-intro/) for the full list.

---

## 8️⃣ Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| 401 Unauthorized | Invalid or expired API key | Regenerate your User key at one.newrelic.com → Profile → API Keys. Ensure it's a User key (starts with `NRAK-`). |
| 403 Forbidden | MCP preview not enabled, or insufficient role permissions | Go to Previews & Trials in the NR UI and enable the MCP Server preview. Confirm your group has the required role. |
| Claude Desktop shows no 🔨 icon | Config not loaded or Node.js missing | Verify `npx` works in your terminal. Check the config file path is correct. Fully restart Claude Desktop (quit from system tray/Task Manager). |
| `claude mcp list` doesn't show newrelic | Config not saved properly | Check `~/.claude.json` for valid JSON. Run `claude mcp add` again. |
| OpenCode MCP tools not appearing | Server not enabled or auth failed | Confirm `"enabled": true` in config. Try `opencode mcp auth newrelic` to re-authenticate. |
| OAuth flow hangs or fails | Browser or popup blocker | Allow popups for the OAuth redirect. Try a different browser. Check that `https://login.newrelic.com` is not blocked by VPN or proxy. |
| Slow or timeout responses | Large NRQL result sets or network latency | Add `LIMIT` or `SINCE` clauses to narrow queries. Check your network connection to New Relic. |

---

## Reference

> See the consolidated reference index: [IC Prerequisites](../draft/incidents/operations/prerequisites.md#reference)
