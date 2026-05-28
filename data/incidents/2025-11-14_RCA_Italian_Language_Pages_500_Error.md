## P2 RCA: Italian Language Pages 500 Error

### Executive Summary

On November 14, 2025, [G2.com](http://G2.com) pages in the Italian language began returning 500 errors. The issue occurred because the site was throwing errors when an Italian translation of a page did not exist. Dan Knox created the incident, Aaron Henderson took command, and Patrick Arnett resolved it by deploying a temporary code fix that reverted the PR which had added Italian as a translated language. Total time to resolution was 57 minutes.

**Severity:** P2    
**Resolution Time:** \~57 minutes    
**Services Impacted:** [G2.com](http://G2.com) — Italian language pages    
**Rootly:** Incident #45 | Jira: SR-213    
**Related Jira:** BG-229 (Update Admin Texts and Retranslate)    
**Example URL:** [https://www.g2.com/it/products/lobster-data-platform/reviews](https://www.g2.com/it/products/lobster-data-platform/reviews)

### Timeline

* **Nov 14, 2:46 PM MST** — Dan Knox creates incident via Rootly
* **Nov 14, 2:47 PM MST** — Aaron Henderson paged via SRE Primary (call, text, push, email)
* **Nov 14, 2:47 PM MST** — Aaron Henderson acknowledges alert via SMS
* **Nov 14, 2:48 PM MST** — Aaron Henderson assigned as Commander
* **Nov 14, 2:57 PM MST** — Incident marked as started
* **Nov 14, 2:58 PM MST** — Patrick Arnett assigned as Resolver
* **Nov 14, 3:55 PM MST** — Incident closed with resolution note

### Root Cause

The Italian language pages were added as a translated language option, but some report and badge translations were missing from the system. When [G2.com](http://G2.com) attempted to render these pages, the absence of Italian translations for certain content types (reports, badges, admin texts) caused unhandled errors resulting in 500 responses. The Admin Text entries in the original language contained incorrect HTML tags, which caused the AI translations into German, French, and Italian to fail (documented in BG-229).

### Impact

* All Italian language pages on [G2.com](http://G2.com) returning 500 errors
* Affected product profiles, categories, and other page types under the `/it/` path
* Impact limited to Italian locale users

### Resolution

Aaron Henderson deployed a temporary code fix that reverted the PR which had added Italian as a translated language. The closing note stated: "Deployed temporary code fix to revert the PR that added Italian as a translated language. Some report and badge translations were missing, which was throwing the 500 errors. These should be handled before re-introducing the Italian PR."

Follow-up ticket BG-229 was created to fix the underlying Admin Text HTML tag issues and retranslate before re-enabling Italian language support.

### Action Items

- [ ] Fix Admin Text HTML tag issues causing translation failures (BG-229 — Engineering)
- [ ] Ensure all content types have Italian translations before re-introducing the Italian language PR (Engineering)
- [ ] Add validation checks for missing translations to prevent 500 errors — graceful fallback to English (Engineering)

---

**Author:** Aaron Henderson | **Date:** Feb 11, 2026 | **Incident:** Nov 14, 2025