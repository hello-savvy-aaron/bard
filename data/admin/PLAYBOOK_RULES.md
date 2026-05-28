# Playbook Conventions & Rules

These rules apply to every playbook under `content/drafts/`. When in doubt, use the template in your directory.

---

## Edit and Publish Workflow

**Every change to a playbook follows this exact sequence. No exceptions.**

1. **Edit the local `.md` file first.** The markdown file is the source of truth. Never edit Confluence directly — changes made in Confluence will be overwritten on the next publish.
2. **Publish to Confluence after every edit.** Once the local file is updated, push it immediately using the `publisher` agent or `publish.sh`:

```bash
bash publish.sh <path-to-file>
```

If the playbook doesn't have a `confluence_page_id` yet, create the page first:

```bash
bash publish.sh create <path-to-file>
```

This creates the Confluence page and writes the page ID back into the file's frontmatter automatically.

3. **Update `last_updated` in frontmatter** whenever you make a meaningful edit.

> ⚠️ **Warning:** Confluence is a mirror, not the source. If you edit Confluence directly, those changes will be lost the next time someone runs `publish.sh`. Always edit the `.md` file.

---

## Frontmatter Schema

Every playbook file begins with a YAML frontmatter block. All fields are required; leave them blank if not yet populated.

```yaml
---
source_incident: ""         # Rootly/incident ID this playbook was derived from (optional)
source_title: ""            # Original alert/incident title (optional)
generated: YYYY-MM-DD       # Date first created
last_updated: YYYY-MM-DD    # Date last edited
confluence_page_id: ""      # Confluence page ID — required for publish.sh to push this file
---
```

### `confluence_page_id`

This field connects the local file to its Confluence page. Once set, `publish.sh` will use it on every push.

- **Leave blank** for new playbooks not yet on Confluence
- **Populate it** either manually (copy the page ID from the Confluence URL) or by running `bash publish.sh create <file>` — which creates the page and writes the ID back automatically
- **Never change it** after it's set unless the Confluence page was recreated at a new ID
- The page ID is the numeric portion of the Confluence URL: `https://g2crowd.atlassian.net/wiki/spaces/SR/pages/`**`1234567890`**`/Page-Title`

---

## Templates

Each subdirectory under `content/drafts/` has its own `PLAYBOOK_TEMPLATE.md`. **Always use the template for your directory** — not the generic `admin/template.md`, which is outdated.

| Directory | Template | Use for |
|---|---|---|
| `content/drafts/alerts/` | `alerts/PLAYBOOK_TEMPLATE.md` | Alert-triggered response playbooks |
| `content/drafts/incidents/operations/` | `incidents/operations/PLAYBOOK_TEMPLATE.md` | Operational procedures (deployments, incident close-out) |
| `content/drafts/types/` | `types/PLAYBOOK_TEMPLATE.md` | Incident type playbooks (code, database, infra) |
| `content/drafts/tools/` | `tools/PLAYBOOK_TEMPLATE.md` | MCP and tool setup guides |

---

## Structure

Every playbook follows this exact section order:

| Section | Required | Notes |
|---|---|---|
| Frontmatter | ✅ | YAML block — do not edit manually |
| `# Title` | ✅ | Plain title — no `->` suffix |
| `## Is this playbook for you?` | ✅ | See format rules below |
| `## Quick Reference` | Optional | Include only when there are 2+ remediation paths |
| Steps 1–6 | ✅ | See step name rules by directory below |
| `## Reference` | ✅ | **Always last. Nothing goes after this section.** |

**Step count is fixed at 6.** Do not add or remove steps. Add sub-sections (`###`) within a step if more detail is needed.

### MCP setup playbooks (`mcps/` directory)

MCP setup playbooks follow a different structure from incident and alert playbooks because they document a sequential setup process rather than an incident response arc. They are **not** bound to the six-step rule. Their numbered sections map to logical setup phases:

- Prerequisites
- Setup: Claude Code
- Setup: OpenCode
- Setup: Claude Desktop
- Troubleshooting
- (Optional) Common Usage Patterns

Use `### 🔧 Method 1: [Name]` for alternative installation approaches within each setup step. Use `### Verify in [Client]` (not a blockquote) as a sub-section after each setup method to confirm the connection works.

---

### Step names by directory

**`alerts/` playbooks** use the standard six-step names:

| Step | Name |
|---|---|
| 1 | `Step 1: Verify the outage` |
| 2 | `Step 2: Engage support` |
| 3 | `Step 3: Investigate` |
| 4 | `Step 4: Remediate` |
| 5 | `Step 5: Verify the fix` |
| 6 | `Step 6: Wrap up` |

**`types/` playbooks** use the standard six-step names (same as alerts).

**`incidents/operations/` playbooks** use context-specific step names because operations procedures don't always follow the alert-response arc. Match the step names to what the step actually does:

- `monitor-deployment.md` — "Verify the deployment is live", "Monitor for regressions", "Engage support", "Remediate", "Verify the fix", "Wrap up"
- `incident-resolution.md` — "Confirm resolution", "Notify the code owner", "Assess follow-up needed", "Create follow-up tickets", "Confirm stability", "Wrap up"

Step 6 is always "Wrap up" in every directory.

---

## Header Levels

| Level | Used for |
|---|---|
| `#` | Page title only |
| `##` | Top-level sections (steps, Reference, Quick Reference) |
| `###` | Sub-sections within a step (🔧 Method N, named topics) |
| `####` | Avoid — use sparingly only if genuinely nested under a `###` |

---

## "Is this playbook for you?" Format

```markdown
## Is this playbook for you?

This playbook is for [one plain sentence. No bold. No links.].

You might be here because:

- [Trigger 1 — what the person saw or received]
- [Trigger 2]
- [Trigger 3]

> 💡 **Key info:** [The single most important thing to identify before acting.]
```

Rules:
- Exactly one sentence for the intro. No bold formatting in the intro sentence.
- Always use a blank line before the bullet list.
- 3 bullets is the norm. 2–4 is acceptable. Never more than 5.
- The `> 💡 **Key info:**` box is always last in this section.

---

## Info Box Types

Use these consistently. Never use plain `Note:` text — always a blockquote with an icon.

| Box | When to use |
|---|---|
| `> 💡 **Key info:**` | Top of "Is this playbook for you?" — orientation/prerequisites |
| `> 📝 **Note:**` | Informational asides — things worth knowing, not warnings |
| `> ⚠️ **Warning:**` | Risk or danger — actions that could make things worse |
| `> 📋 **See also:**` | Cross-playbook references — always include a link and one-line description |
| `> ⚠️ **Priority:**` | Urgency callout inside Step 2 |

**Verify subsection** — use a plain `### Verify` heading (not a blockquote) at the end of each setup step in MCP playbooks to confirm the connection works. Example:

```markdown
### Verify in Claude Code

Run `/mcp` inside Claude Code. You should see the server listed as connected.
```

Do **not** use `> ✅ **Verify:**` — it is not a recognized blockquote type and does not render correctly in Confluence.

---

## Method Headers

Whenever a step has multiple approaches, use numbered method headers:

```markdown
### 🔧 Method 1: [Name] (recommended)
### 🔧 Method 2: [Name]
### 🔧 Method 3: [Name]
```

Rules:
- Always `###` level — never `##` or `####`
- Always the 🔧 icon prefix
- Add `(recommended)` to the preferred method
- If there are 4+ methods, consider a table instead (see uptime-kuma Step 3)

---

## Cross-Playbook References

Always use the `> 📋 **See also:**` format — never plain text or a bare link:

```markdown
> 📋 **See also:** [Playbook Name](relative/path.md) — one sentence on when to use it.
```

Use relative paths. Verify the path resolves correctly from the file's location before publishing.

---

## Step 6: Wrap up

Step 6 always points to the shared [Incident Resolution](../operations/resolution.md) playbook for the common wrap-up procedure (Rootly close-out, stakeholder comms, follow-up tickets, post-mortem assessment). The body of Step 6 in each playbook contains **only the items that are specific to that playbook type** — not a re-listing of the shared steps.

**Pattern:**

```markdown
## 6️⃣ Step 6: Wrap up

> 📋 **See also:** [Incident Resolution](../operations/resolution.md) — the shared wrap-up procedure covering Rootly close-out, stakeholder comms, follow-up tickets, and post-mortem assessment.

[Type]-specific items to complete before or alongside that checklist:

- [ ] [Type-specific action]
- [ ] [Type-specific action]
```

**What belongs here (type-specific only):**
- Actions that only apply to this incident type (e.g., Gandalf `/resume` for code rollbacks, Terraform reconciliation for Cloudflare changes, CronWorkflow re-run verification for Argo)
- Anything the shared resolution playbook doesn't cover

**What does NOT belong here (lives in resolution.md):**
- Rootly close-out steps
- Stakeholder notification
- Post-mortem threshold guidance
- Follow-up Jira ticket creation (generic)

After the checklist, every playbook must include a `### Reviewer Sign-off` sub-section with the standard reviewer table:

```markdown
### Reviewer Sign-off

| Reviewer | Role | Status | Date | Notes |
|---|---|---|---|---|
| Ankesh Thukar | | ⏳ Pending | — | |
| Patrick Arnett | | ⏳ Pending | — | |
| Flavius Buzila | | ⏳ Pending | — | |
| Jack Shuff | | ⏳ Pending | — | |
| Dushyant Rahagandale | | ⏳ Pending | — | |
| Tomas Caraccia | | ⏳ Pending | — | |
```

Rules:
- The table always appears after the checklist and before the `---` divider that precedes `## Reference`
- Status values: `✅ Approved`, `⏳ Pending`, `❌ Changes Requested`, `⚠️ Conditional`
- Date format: `YYYY-MM-DD`. Use `—` until signed off
- Do not use `[ ]` checkbox syntax in table cells — it does not render in Confluence
- The Role column is intentionally left blank in the template; fill in context-specific roles as needed

---

## Tone & Style

- **Direct.** No filler. Every sentence earns its place.
- **Imperative.** Steps tell you what to do, not what to consider doing.
- **Lowercase step names.** `## 3️⃣ Step 3: Investigate` not `Investigating`.
- **No em-dash abuse.** Use it for asides, not as a bullet replacement.
- **Code blocks for all commands.** Even single-line commands go in backtick blocks.

---

## Review Schedule

Playbooks must be reviewed and verified on a **quarterly** cycle. After every incident that reveals a gap, the relevant playbook must be updated immediately.

**Review triggers:**
- Quarterly scheduled review (January, April, July, October)
- After any incident where the playbook was used and found incomplete or wrong
- After infrastructure or architecture changes that affect the playbook
- After a new team member follows the playbook and identifies issues

**Review process:**
1. Update `last_verified` in frontmatter to the review date
2. Verify all links, commands, and URLs still work
3. Confirm the escalation contacts and Slack channels are current
4. Bump the `version` field
5. Publish to Confluence via `publish.sh`
