# Bard

G2's infrastructure knowledge base and autonomous monitoring system.

Bard is the single source of truth for SRE documentation, incident RCAs, postmortems, playbooks, and daily system health reports. It also runs **Night's Watch** — the autonomous monitoring agent that checks G2's infrastructure on demand and generates health reports.

---

## Running a Health Check

```bash
# Full check + daily report (default)
bash monitor.sh

# Issues check only — no report generated
bash monitor.sh --check

# Generate today's report only — skip subagent checks
bash monitor.sh --report
```

The Bard will:
1. Check all systems (Argo Workflows, ArgoCD, New Relic, Coralogix)
2. Update `data/issues.md` with open/resolved issues
3. Send Slack DMs for new or escalating issues
4. Generate the daily health report
5. Publish the report to Confluence
6. Post a Slack summary
