---
source_incident: ""
source_title: "Observability MCP Setup"
generated: 2026-03-28
last_updated: 2026-03-28
confluence_page_id: "6121652231"
---

# Observability MCP Setup

---

## Is this playbook for you?

This playbook is for configuring the core set of MCP servers needed for observability and incident response at G2.

You might be here because:

- You want to connect Claude Code, OpenCode, or Claude Desktop to G2's observability stack
- You're setting up your environment for on-call or incident response work
- You need to know which MCPs to install and in what order

> 💡 **Key info:** These MCPs are for **troubleshooting production issues** — not general AI coding or IDE optimization. Don't load all of them by default; enable what you need for the task at hand.

---

## The Core Observability MCPs

| MCP | Priority | Purpose |
|---|---|---|
| **New Relic** | Must have | Performance monitoring, error tracking, traces |
| **GitHub** | Must have | "What changed? When was this deployed?" |
| **Kubernetes** | Must have (if you deploy services) | Pod health, container logs, service status |
| **Coralogix** | Nice to have | Log search and analysis when New Relic logs aren't enough |

**Minimum to be effective:** New Relic + GitHub.

---

## Role-Based Minimum Setup

| Role | Required MCPs |
|---|---|
| Full-stack engineers | New Relic, GitHub, Kubernetes (if you deploy services) |
| Data engineers | New Relic, GitHub, Kubernetes (if pipelines run in containers) |
| Platform engineers | New Relic, GitHub, Kubernetes, Coralogix |
| Data scientists | New Relic, GitHub |

---

## Quick Setup (Claude Desktop)

Copy this config into your Claude Desktop config file:

- **macOS:** `~/Library/Application Support/Claude/claude_desktop_config.json`
- **Windows:** `%APPDATA%\Claude\claude_desktop_config.json`

```json
{
  "mcpServers": {
    "newrelic": {
      "command": "npx",
      "args": ["-y", "@newrelic/mcp-server"],
      "env": {
        "NEW_RELIC_API_KEY": "YOUR_KEY_HERE",
        "NEW_RELIC_ACCOUNT_ID": "YOUR_ACCOUNT_ID"
      }
    },
    "github": {
      "command": "npx",
      "args": ["-y", "@modelcontextprotocol/server-github"],
      "env": {
        "GITHUB_PERSONAL_ACCESS_TOKEN": "YOUR_TOKEN_HERE"
      }
    },
    "kubernetes": {
      "command": "npx",
      "args": ["-y", "@kubernetes/mcp-server"],
      "env": {
        "KUBECONFIG": "/Users/YOUR_USERNAME/.kube/config"
      }
    },
    "coralogix": {
      "command": "npx",
      "args": ["-y", "@coralogix/mcp-server"],
      "env": {
        "CORALOGIX_API_KEY": "YOUR_KEY_HERE",
        "CORALOGIX_ENDPOINT": "https://ng-api-http.coralogix.us"
      }
    }
  }
}
```

> ⚠️ **Warning:** Do not commit API keys to git. Store them in environment variables or in a gitignored config file.

After saving, **fully quit and relaunch Claude Desktop**. MCP servers do not load until you restart.

---

## Getting Your Credentials

### New Relic (~5 min)

1. Go to [https://one.newrelic.com](https://one.newrelic.com)
2. Click profile → **API Keys**
3. Create a **User** API key named `Claude Desktop`
4. Copy the key (starts with `NRAK-`)
5. Your Account ID is visible in the URL after logging in

> 📋 **See also:** [New Relic MCP Setup](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6041862150/New+Relic+MCP+Setup) — detailed setup with OAuth and Claude Code instructions.

### GitHub (~3 min)

1. Go to [https://github.com/settings/tokens](https://github.com/settings/tokens)
2. Generate a new token (classic)
3. Select scopes: `repo`, `read:org`, `read:user`
4. Copy the token (starts with `ghp_`)

### Coralogix (~5 min)

1. Go to your Coralogix dashboard
2. Navigate to **Settings → API Keys**
3. Copy the API key
4. G2's endpoint is `https://ng-api-http.coralogix.us`

> 📋 **See also:** [Coralogix MCP Setup](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6122471425/Coralogix+MCP+Setup) — full setup with OpenCode and Claude Code instructions.

---

## Verify Your Setup

After restarting Claude Desktop, test each server with a quick prompt:

```
Show me my New Relic applications
```

```
Show me recent commits in g2crowd/marketplace
```

```
List pods in the default namespace
```

```
Search Coralogix for errors in the last hour
```

---

## Troubleshooting

### MCP not showing up

- Did you restart Claude Desktop?
- Is the JSON valid? (no trailing commas, no missing braces)
- Run the package directly to confirm it works: `npx -y @newrelic/mcp-server`

### Authentication failed

- Double-check you copied the full key
- Verify the key has the correct permissions (User key for New Relic, not an Ingest key)

---

## Reference

> See the consolidated reference index: [IC Prerequisites](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6122405889/IC+Prerequisites)
