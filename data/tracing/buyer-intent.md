# Pattern #2: buyer-intent-api (Ruby/Rails unstructured blob)

**App:** buyer-intent-api | **Subsystem:** buyer-intent-api-sidekiq-deployment | ~5.7K errors/day

## Problem
Ruby ActiveJob errors land as a single unstructured string in `$d.logRecord.body`. The exception class (`ActiveRecord::RecordNotUnique`), inner cause (`PG::UniqueViolation`), constraint name, and job ID are all buried in raw text with no fields extracted.

## Root Cause
Unlike pattern #1, the log arrives as a single record — the shipper is fine. The problem is post-ingestion: no Coralogix parsing rule extracts structured fields.

## Fix
Write a Coralogix `PARSE` rule with regex to extract named groups from the raw body:

- `exception_class`
- `pg_error`
- `constraint_name`
- `job_id`

## Status
Identified. Not yet explored in detail.
