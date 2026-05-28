# P2 RCA: Support Portal Bad Gateway

Aug 27-28, 2025: support.g2.com bad gateway when submitting cases. Multi-day issue.

## Root Cause

Salesforce integration - users with both SF and customer accounts had TPAL conflicts.

## Resolution

Revoke Third Party Account Links. Long-term: GTM Ops database cleanup.

## Action Items

- [ ] Complete database cleanup project
- [ ] Document TPAL troubleshooting

---

**Author:** Aaron Henderson | **Date:** Nov 5, 2025 | **Resolver:** Matt Gross
