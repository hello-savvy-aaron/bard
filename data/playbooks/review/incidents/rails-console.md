---
source_incident: ""
source_title: "Rails Console"
generated: 2026-03-31
last_updated: 2026-04-01
confluence_page_id: "6137184258"
version: "0.2"
owner: "Platform"
last_verified: 2026-04-01
---

# Rails Console

> 🚨 **LAST RESORT ONLY.** Before opening a production console, ask yourself: can you get the same information from New Relic, Coralogix, Argo, etc. in an acceptable timeframe? If yes — use those instead. This method exists for emergencies where NO OTHER PATH EXISTS.  Also, it is for **reading data and investigation only**. Do not attempt fixes from the console. Close the shell the moment you are done.

---

## Prerequisites

- **AWS SSO** — you must be logged in with a valid AWS session and security token before connecting. FreeLens will hang indefinitely without it.  Your AWS SSO profile must also have the correct account access.

---

## 🔧 Method 1: FreeLens (recommended for visual access)

1. Open **FreeLens**, available at https://freelensapp.github.io/
2. In the left sidebar, you will see your clusters **development**, **tools** and **production**
3. Click the **production cluster** if needed (can the issue be worked in staging?)
4. In the left nav, click **Pods**
5. At the top of the pod list, open the **namespace dropdown** (defaults to "All Namespaces")
6. Filter to the namespace you need — for UE, select the UE namespace to isolate UE pods
7. Click the pod you want to shell into — e.g., **`www-rollout`**
8. In the detail panel that slides out on the right, click the **Pod Shell** button
9. Inside the shell, run:

```bash
bundle exec rails c
```

10. You are now in the production Rails console. **Read and investigate only.**
11. When done: type `exit` and **close the shell immediately** — do not leave it open.

---

## 🔧 Method 2: Other tools (equivalent access)

The same pod shell access is available through **OpenLens**, **k9s**, `kubectl exec`, and other Kubernetes tools. The steps differ by tool but the principle is identical: get a shell on the pod, run `bundle exec rails c`, exit when done.

---

> ⚠️ **Reminder:** Close the shell the moment your investigation is complete. An open production console is a live risk.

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

## Reference

> See the consolidated reference index: [IC Prerequisites](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/6122405889/IC+Prerequisites)
