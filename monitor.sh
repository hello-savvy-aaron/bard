#!/bin/bash
# Night's Watch — On-Demand Health Monitor
#
# Runs the Night's Watch Commander to check G2's infrastructure and
# generate the daily system health report. All output lives in Bard:
#   data/reports/system-health/  — daily health reports
#   data/issues.md               — open/resolved issue tracker
#   data/incidents/              — incident RCAs
#   data/post-mortems/           — postmortems
#
# Usage:
#   bash monitor.sh              # full check + daily report (default)
#   bash monitor.sh --check      # issues check only, no report
#   bash monitor.sh --report     # generate today's report, skip checks
#   bash monitor.sh --help       # show this message
#
# One-shot from anywhere:
#   cd /Users/ahenderson/dev/bard && bash monitor.sh

set -euo pipefail

BARD_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATE=$(date -u +%Y-%m-%d)
TS=$(date -u +%Y-%m-%dT%H:%M:%SZ)

# ── Parse args ────────────────────────────────────────────────────────────────

MODE="full"

for arg in "$@"; do
  case "$arg" in
    --check)   MODE="check"  ;;
    --report)  MODE="report" ;;
    --help|-h)
      sed -n '/^# Usage/,/^[^#]/p' "$0" | grep '^#' | sed 's/^# \{0,2\}//'
      exit 0
      ;;
    *)
      echo "Unknown argument: $arg" >&2
      echo "Usage: bash monitor.sh [--check | --report | --help]" >&2
      exit 1
      ;;
  esac
done

# ── Build prompt ───────────────────────────────────────────────────────────────

case "$MODE" in
  full)
    PROMPT="Night's Watch full cycle at $TS. Run a full health check: dispatch all subagents (argo-workflows, argo-cd, new-relic, coralogix), update data/issues.md with findings, send Slack alerts for any WARNING or ALERT issues, then generate today's system health report for $DATE. Write the report to data/reports/system-health/system-health-$DATE.md, publish it to Confluence, and post a Slack summary."
    LABEL="Full check + report"
    ;;
  check)
    PROMPT="Night's Watch check-only cycle at $TS. Dispatch all subagents (argo-workflows, argo-cd, new-relic, coralogix) and update data/issues.md with findings. Send Slack alerts for any WARNING or ALERT issues. Do not generate a health report."
    LABEL="Check only"
    ;;
  report)
    PROMPT="Night's Watch report-only cycle at $TS. Generate today's system health report for $DATE. Read data/issues.md for current open issues, query all data sources, write the report to data/reports/system-health/system-health-$DATE.md, publish to Confluence, and post a Slack summary. Skip the subagent health check cycle."
    LABEL="Report only"
    ;;
esac

# ── MCP preflight ─────────────────────────────────────────────────────────────
# Smoke-test critical MCPs before launching the commander.
# A failed MCP means a whole subsystem goes dark — catch it early.

check_mcp() {
  local name="$1"
  local url="$2"
  local header="${3:-}"
  local http_code

  if [[ -n "$header" ]]; then
    http_code=$(curl -s -o /dev/null -w "%{http_code}" --max-time 8 \
      -H "$header" \
      -H "Accept: text/event-stream" \
      "$url" 2>/dev/null)
  else
    http_code=$(curl -s -o /dev/null -w "%{http_code}" --max-time 8 \
      -H "Accept: text/event-stream" \
      "$url" 2>/dev/null)
  fi

  # 200/405 = endpoint reachable and auth accepted (405 = wrong method, not auth)
  # 401/403 = auth failure  |  000 = unreachable  |  302 = OAuth redirect (not configured)
  case "$http_code" in
    200|405|400) return 0 ;;
    401|403)     echo "  ✗ $name  — auth failure (HTTP $http_code)" >&2; return 1 ;;
    302|301)     echo "  ✗ $name  — OAuth redirect (not configured, HTTP $http_code)" >&2; return 1 ;;
    000)         echo "  ✗ $name  — unreachable (timeout or DNS failure)" >&2; return 1 ;;
    *)           echo "  ✗ $name  — unexpected HTTP $http_code" >&2; return 1 ;;
  esac
}

check_local_cmd() {
  local name="$1"
  local cmd="$2"
  if ! command -v "$cmd" &>/dev/null; then
    echo "  ✗ $name  — command not found: $cmd" >&2
    return 1
  fi
  return 0
}

MCP_ERRORS=0

check_mcp     "new-relic"  "https://mcp.newrelic.com/mcp/"  "Api-Key: ${NEWRELIC_API_KEY:?set NEWRELIC_API_KEY}" || MCP_ERRORS=$((MCP_ERRORS + 1))
check_local_cmd "atlassian" "mcp-atlassian"                                                              || MCP_ERRORS=$((MCP_ERRORS + 1))
check_mcp     "coralogix"  "https://api.us1.coralogix.com/mgmt/api/v1/mcp" \
                           "Authorization: Bearer ${CORALOGIX_API_KEY:?set CORALOGIX_API_KEY}"          || MCP_ERRORS=$((MCP_ERRORS + 1))

if [[ $MCP_ERRORS -gt 0 ]]; then
  echo "" >&2
  echo "❌  $MCP_ERRORS critical MCP(s) are not working. The commander will be missing data." >&2
  echo "    Fix the MCPs above before running monitor.sh, or the run will produce incomplete results." >&2
  echo "" >&2
  exit 1
fi

GUI_PID=$(ps aux | awk '/OpenCode.app.*serve/{print $2}' | head -1)
if [[ -n "$GUI_PID" ]]; then
  echo "❌  OpenCode GUI is running (PID $GUI_PID). opencode run cannot start while the GUI is open." >&2
  echo "    Quit the OpenCode app (Cmd+Q) and re-run monitor.sh." >&2
  echo "" >&2
  exit 1
fi

# ── Run ───────────────────────────────────────────────────────────────────────

cd "$BARD_DIR"

echo ""
echo "🏰  Night's Watch"
echo "   Mode:  $LABEL"
echo "   Date:  $DATE"
echo "   Time:  $TS"
echo ""

opencode run --agent commander "$PROMPT"

echo ""
echo "Done. $(date '+%I:%M %p')"
