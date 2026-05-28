---
source_incident: ""
source_title: "Assess Severity"
generated: 2026-03-28
last_updated: 2026-04-01
confluence_page_id: "6122307596"
version: "0.2"
owner: "Platform"
last_verified: 2026-04-01
---

# Assess Severity

---

## Is this playbook for you?

This playbook is for determining the severity of a production issue and deciding which process to follow.

You might be here because:

- You've confirmed something is broken and need to decide whether to declare a Rootly incident
- Another playbook directed you here to assess severity before proceeding
- You're not sure whether the issue is a "911" or a support case

> 💡 **Key info:** G2 uses a four-level severity system (SEV-0 through SEV-3) owned by the Support team. **SEV-0 is the only severity that triggers a Rootly incident.** Everything else becomes a support case.

---

## 1️⃣ Step 1: Assess severity

Use the table below to assign a severity. If you're unsure, assume higher and downgrade after the incident — never the other way around.

| Severity | Definition | Examples |
|---|---|---|
| **SEV-0** — Critical | A widespread outage affecting many users. Major functionality affected. Entire site or important pages are down for all or most users. | g2.com returning 500 for all users, category pages completely down, unable to leave reviews site-wide |
| **SEV-1** — High | A product or feature is broken in a way that **blocks use**, OR impacts **3+ customers or $100K+ combined ACV**. Other areas of the product work normally. | Integration completely broken for a customer, Buyer Intent not tracking for multiple customers |
| **SEV-2** — Medium | A product or feature is degraded but **does not block use** (workaround exists), OR impacts **fewer than 3 customers / under $100K ACV**. | A dashboard filter is broken but data is accessible another way, in-app error that doesn't block the flow |
| **SEV-3** — Low | A small defect or cosmetic issue with **no functional impact**. | Broken image, slow upload with no data loss, minor display error |

> ⚠️ **Live event exception:** If a customer is holding a live event and experiences a serious functional issue (such as cannot collect reviews) — even if isolated to them — treat it as SEV-0.

### Decision tree

```
Issue confirmed
    |
    +-- Are many/most users unable to use core functionality?
    |       +-- YES --> SEV-0 — Declare Rootly incident immediately
    |       +-- NO --> continue
    |
    +-- Is a product/feature blocked for 3+ customers or $100K+ ACV?
    |       +-- YES --> SEV-1 — Open support case in #sev1-bug-hub
    |       +-- NO --> continue
    |
    +-- Is functionality degraded but a workaround exists?
    |       +-- YES --> SEV-2 — Open support case
    |       +-- NO --> continue
    |
    +-- Is the issue cosmetic with no functional impact?
    |       +-- YES --> SEV-3 — Open support case
    |
    +-- Unsure? --> Assume HIGHER severity. Downgrade later.
```

---

## 2️⃣ Step 2: Choose the right process

| Severity | What to do |
|---|---|
| **SEV-0** | Declare a Rootly incident immediately → `/incident new` in Slack. This is the only severity that uses the 911 / Rootly process. When you select an Incident Type in Rootly (Code Breakage, Data Issue, Infrastructure), the corresponding playbook is attached automatically. |
| **SEV-1, 2, 3** | Open a support case. Post in `#sev1-bug-hub` in Slack.

> 📋 **See also:** [FY26 Bug Fix and Response Process Framework](https://g2crowd.atlassian.net/wiki/spaces/CustomerSupport/pages/4486627332) — the Support team's authoritative severity definitions and triage process, including response time SLAs and communication templates.

Note: The on-call SRE is expected to maintain strict SLAs.  Any new production incident should be acknowledged within 5 minutes, and within 15 minutes there should be an assigned Incident Resolver, an idea of the root cause, and a fix underway.

---

## 3️⃣ Step 3: Declare a SEV-0 Rootly incident (SEV-0 only)

If you have confirmed the incident and determined it is a SEV-0, declare the incident immediately. Do not wait until you've investigated.

1. From any Slack channel (not in a thread): `/incident new`
2. Fill in:
   - **Title** — clear description of what's broken (e.g., "g2.com category pages returning 500 errors")
   - **Summary** — additional details about the outage, scope, impact, steps to reproduce, etc...
   - **Link** — URL to reproduce
3. Rootly creates a dedicated incident channel named `#911-[title]` and posts a link to it in `#911`
4. **All investigation, updates, and decisions happen in that channel** — not in `#911`, not in DMs, not in team channels

> ⚠️ **Warning:** Everything in the incident channel feeds directly into the auto-generated post-mortem. Anything discussed outside it will have to be reconstructed by hand later.

---

## 4️⃣ Step 4: Downgrade if warranted


During triage, if the issue turns out to be less severe than initially assessed:

- **SEV-0 → lower**: Resolve or cancel the Rootly incident. Open a support case for the actual severity. Post a note in the incident channel explaining the downgrade, cancel the incident.
- **Between SEV-1/2/3**: Update the support case severity and communicate the revised expectation to the case submitter.

> 📝 **Note:** Downgrading is normal and expected as new information becomes available.

---

## 5️⃣ Step 5: Wrap Up

For SEV-0 incidents, continue to investigate, remediate, and resolve the incident.

> 📋 **See also:** [Incident Resolution](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6121947153/Incident+Resolution) — shared wrap-up procedure covering Rootly close-out, stakeholder comms, follow-up tickets, and post-mortem.

Note: a complete Post-mortem is **required for every SEV-0 incident** and must be completed within 48 hours of incident resolution. SEV-1/2/3 are handled as support cases and do not follow the Rootly incident process.

### Reviewer Sign-off

| Reviewer | Role | Status | Date | Notes |
|---|---|---|---|---|
| Ankesh Thukar | | ⏳ Pending | — | |
| Patrick Arnett | | ⏳ Pending | — | |
| Flavius Buzila | | ⏳ Pending | — | |
| Jack Shuff | | ⏳ Pending | — | |
| Dushyant Rahagandale | | ⏳ Pending | — | |
| Tomas Caraccia | | ⏳ Pending | — | |

---

---

## Reference

> See the consolidated reference index: [IC Prerequisites](../shared/prerequisites.md#reference)

| Severity definitions | [FY26 Bug Fix and Response Process Framework](https://g2crowd.atlassian.net/wiki/spaces/CustomerSupport/pages/4486627332) |
| SEV-1 hub | `#sev1-bug-hub` in Slack |
