---
confluence_page_id: "6122471455"
---

# tonic-structural (.NET multiline split)

**App:** tonic-structural | **Subsystem:** tonic-worker | ~132K errors/day

## Problem
.NET stack traces are split into individual log records by the log shipper. Each `at System.Net...` frame and each `--- End of inner exception ---` marker arrives as its own log entry. Coralogix can't correlate them.

## Root Cause
The log shipper (Fluent Bit / OTel collector) reads stdout line-by-line, treating every `\n` as a new record.

## Fix
Add a multiline parser to the Fluent Bit / OTel collector config (managed via kustomize).

The parser should treat lines starting with `[` or a timestamp as **new log starts**, and lines starting with whitespace, `at`, or `---` as **continuations**.

## Impact
~132K daily entries collapses to ~19K actual exceptions. Enables Coralogix Unified Stack Trace parsing.

## Status
Diagnosed. Fix not yet implemented.
