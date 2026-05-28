## P2 RCA: Grid Reports 500 Error in myG2

### Executive Summary

On October 29, 2025, Grid Reports in myG2 began returning 500 errors when customers tried to access them. Aaron Henderson identified the issue as caused by a recent grid-related code change, pushed a revert PR (#35506), and resolved the incident within 39 minutes.

**Severity:** P2    
**Resolution Time:** \~39 minutes    
**Services Impacted:** MyG2 — Grid Reports    
**Rootly:** Incident #37 | Jira: SR-206    
**GitHub PR:** [#35506 — fix: Revert "fix: add region_id to grid report cache key"](https://github.com/g2crowd/ue/pull/35506)

### Timeline

* **Oct 29, 3:29 PM MDT** — Incident created, in triage
* **Oct 29, 3:32 PM MDT** — Aaron Henderson posts update: "pushing a PR to revert the last grid change"
* **Oct 29, 3:34 PM MDT** — Aaron Henderson assigned as Commander and Resolver
* **Oct 29, 3:35 PM MDT** — Incident marked as started; Tomas Caraccia and Vatsal Singh paged (Level 2)
* **Oct 29, 3:37 PM MDT** — GitHub PR #35506 attached (revert of grid cache key change)
* **Oct 29, 3:45 PM MDT** — PR approved by tunacasserole
* **Oct 29, 3:46 PM MDT** — PR merged into main
* **Oct 29, 4:15 PM MDT** — Incident mitigated and resolved
* **Oct 30, 2:15 AM MDT** — Deepan Kumar formally closes incident

### Root Cause

A recent code change that added `region_id` to the grid report cache key caused 500 errors when accessing Grid Reports in myG2. The cache key change introduced incompatibility with existing cached data or rendering logic.

### Impact

* Grid Reports inaccessible in myG2 for all customers
* 500 errors when attempting to view grid report data
* Customer strategy and analytics workflows disrupted

### Resolution

Aaron Henderson reverted the problematic grid cache key change via PR #35506. The revert was merged and deployed, restoring Grid Report functionality.

### Action Items

- [ ] Investigate root cause of why region_id in cache key caused 500s before re-introducing the change (Engineering)
- [ ] Add staging validation for grid report cache key changes (Engineering)

---

**Author:** Aaron Henderson | **Date:** Feb 11, 2026 | **Incident:** Oct 29, 2025
