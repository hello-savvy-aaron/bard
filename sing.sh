#!/bin/bash
# The Bard (Playbook Improver)
#
# Perpetually improves existing playbooks by resolving TODO comments.
# All logic lives in .opencode/agents/bard.md
#
# Usage:
#   cd /Users/ahenderson/dev/bard
#   caffeinate -i bash sing.sh
#
# One-shot mode (run once and exit):
#   ONCE=1 bash sing.sh
#
# Custom interval (in seconds):
#   INTERVAL=300 bash sing.sh  # 5 minutes

CYCLE_INTERVAL=${INTERVAL:-600}
cycle=0

echo "The Bard (Playbook Improver) starting."
echo "---"
echo "Cycle interval: $(( CYCLE_INTERVAL / 60 )) minutes"
echo ""

while true; do
  cycle=$((cycle + 1))
  ts=$(date -u +%Y-%m-%dT%H:%M:%SZ)
  echo ""
  echo "$(date '+%I:%M %p') — Cycle $cycle"

  opencode run --agent the Bard \
    "Cycle #$cycle at $ts. Execute one improvement cycle. Scan playbooks/, find TODOs, resolve them, report summary."

  echo "$(date '+%I:%M %p') — Cycle $cycle done."

  if [ "$ONCE" = "1" ]; then
    echo "One-shot mode. Exiting."
    exit 0
  fi

  echo "Next cycle in $(( CYCLE_INTERVAL / 60 ))m."
  sleep "$CYCLE_INTERVAL"
done