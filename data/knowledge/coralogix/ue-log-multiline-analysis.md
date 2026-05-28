---
confluence_page_id: "6122078265"
---

# UE Multi-Line Log Fragmentation — Findings

## The Problem

The `ue` Rails/Puma application running on `ue-www-rollout` emits multi-line output for every web request. Kubernetes captures each physical line as a separate log entry. The OTEL filelog receiver then ships each line individually to Coralogix with no knowledge that they belong together.

**Result:** A single Rails 500 error that produces ~30–50 lines of output in the real log arrives in Coralogix as 30–50 completely separate, unlinked records.

---

## Evidence

Request ID `f7e282b19b217e6c8a49b992dcaffb06` was examined end-to-end. It produced **33 separate Coralogix log entries** across a 54ms window, all tagged `logtag: F` (Full — each line treated as its own complete entry):

```
[f7e282b19b217e6c8a49b992dcaffb06] poison-check:no  products/grids#show  /reports/88420824...  ← opener
[f7e282b19b217e6c8a49b992dcaffb06]                                                               ← blank
[f7e282b19b217e6c8a49b992dcaffb06] ActionView::Template::Error (Missing partial web_style/js_embeds/_image_fallbacks...)
[f7e282b19b217e6c8a49b992dcaffb06] Caused by: ActionView::MissingTemplate (Missing partial...)
[f7e282b19b217e6c8a49b992dcaffb06]
[f7e282b19b217e6c8a49b992dcaffb06]     10:
[f7e282b19b217e6c8a49b992dcaffb06]     11:     = yield :metatags
[f7e282b19b217e6c8a49b992dcaffb06]     13:     = render 'web_style/js_embeds/image_fallbacks'  ← offending line
[f7e282b19b217e6c8a49b992dcaffb06]     14:     = render 'web_style/js_embeds/favicon_fallback'
...
[f7e282b19b217e6c8a49b992dcaffb06] app/views/layouts/application.embed.slim:1                   ← backtrace
[f7e282b19b217e6c8a49b992dcaffb06] app/controllers/products/grids_controller.rb:11:in `show'
[f7e282b19b217e6c8a49b992dcaffb06] app/controllers/concerns/gvl_stall_timer.rb:9:in `time_gvl_stall'
[f7e282b19b217e6c8a49b992dcaffb06] config/initializers/llm_user_rendering.rb:55:in `call'
[f7e282b19b217e6c8a49b992dcaffb06] lib/rack/invalid_mime_type_handler.rb:8:in `call'
... (backtrace duplicated a second time, 10 more frames)
```

---

## Log Format

Every `ue` web log line follows the foreman prefix format:

```
HH:MM:SS web.1   | [<32-char-hex-request-id>] <content>
```

A complete Rails request cycle produces lines in this sequence:

| Line type | Example content | New entry? |
|---|---|:---:|
| Request opener | `poison-check:no products/grids#show /reports/...` | ✅ YES |
| Blank | *(empty)* | ❌ continuation |
| Exception | `ActionView::Template::Error (Missing partial...)` | ❌ continuation |
| Cause chain | `Caused by: ActionView::MissingTemplate (...)` | ❌ continuation |
| Alt cause | `Information for cause: NoMethodError (...):` | ❌ continuation |
| Template source | `13: = render 'web_style/js_embeds/...'` | ❌ continuation |
| Backtrace frame | `app/controllers/products/grids_controller.rb:11:in 'show'` | ❌ continuation |
| Gem frame | `lib/rack/bot_detector.rb:38:in 'call'` | ❌ continuation |

> **Note:** The `poison-check:` token is the universal opener for every web request, confirmed across 10+ different exception types on the same day.

---


## Root Cause

The OTEL filelog receiver reads `/var/log/pods/ue_*/main/*.log` line by line. Without a `multilineConfigs` entry for the `ue` namespace, it has no way to know that backtrace lines belong to the preceding exception line. Each physical newline = one Coralogix record.

The `logtag: F` (Full) value from the container runtime confirms every line is marked as a self-contained entry at the CRI layer — multiline merging **must happen at the OTEL filelog receiver level**, not at the container runtime.

---

## The Fix

Add a `multilineConfigs` entry to the OTEL Helm values using `poison-check:` as the `firstEntryRegex` anchor:

```yaml
- namespaceName:
    value: ue
  containerName:
    value: main
  firstEntryRegex: "^\\d{2}:\\d{2}:\\d{2} web\\.\\d+\\s+\\|\\s+\\[[a-f0-9]{32}\\] poison-check:"
```

The OTEL recombine processor will buffer lines until it sees the next `poison-check:` opener, then flush the accumulated buffer as a single log entry.

---

## What Changes After the Fix

| Before | After |
|---|---|
| 33 separate Coralogix records per exception | 1 record containing the full exception |
| Backtrace frames appear as orphaned Info-severity lines | Complete stack trace visible in a single entry body |
| Searching by exception class returns no context | Exception message + full backtrace in one searchable record |
| Impossible to correlate request → error without manual request ID lookup | Request metadata + error + backtrace unified |

---

## Deployment

| Field | Value |
|---|---|
| **PR** | https://github.com/g2crowd/configuration/pull/3487 |
| **Scope** | Development cluster only (`helm/shared/coralogix/development/values.yaml`) |
| **Next step** | Validate in development, then duplicate to `production/values.yaml` |
| **Validation query** | Filter `applicationname = development`, `subsystemname = ue-www-rollout`, search for `poison-check:` — exception entries should now contain the full backtrace in a single record body |

---

## Open Questions

1. **Does `ue-staging-1` / `ue-staging-2` also need this?** Both appeared as distinct Coralogix applications — they likely have the same foreman log format and same problem.
2. **Are other non-web containers affected?** The `sidekiq` container in `ue-shared-sidekiq-deployment` has a different foreman prefix (`sidekiq.1`) and different log structure — separate investigation needed if desired.
3. **Does development even generate real Rails exceptions?** The development cluster may have low traffic. Staging or production validation may be more meaningful.
