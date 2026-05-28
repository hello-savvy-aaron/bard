UE Analysis: Kubernetes Config + Log Health

Date: 2026-03-29 | Scope: kustomize/Marketplace/ue/ + UE logs (New Relic + Coralogix) | Analyst: Aaron Henderson / Sisyphus

Executive Summary

Two active problems. One is an incident: BuyerIntent::Interaction::QueryError went from zero to 560K errors/week in 6 days and is still climbing — customers aren't getting reports. The second is structural: UE Sidekiq logs are completely opaque to Coralogix because the JSON payload is trapped behind a pid=N tid=XXX LEVEL: prefix. Everything else on this list is chronic noise or missing guardrails.

Sidekiq error rate: 2% → 12% in 7 days. Accelerating.

The Numbers

Metric	Value	Status
Web transactions/week	64.9M	✅ Healthy
Web error rate	0.1–0.3% (declining)	✅ Good
Sidekiq transactions/week	16.0M	✅ Healthy
Sidekiq error rate	2% → 12% climbing	🔴 Critical
Total Sidekiq errors/week	833,516	🔴 Critical
Unique Sidekiq error classes	83	⚠️ High noise
#1 error: BuyerIntent QueryError	559,947	🔴 Acute — started March 23
Network errors (SSL/timeout/socket)	~16K/day	⚠️ Chronic
🔴 Critical

1. BuyerIntent dimension filters missing — 560K errors/week (PE-850)

Three filters removed/renamed ~March 23 broke BuyerIntent::ProcessReportJob on every execution. Sidekiq retries (up to 25x with exponential backoff) are compounding the volume daily.

Missing Filter	Errors/Week
category_pageviews_gteq	292,535
buying_stage_in	243,263
total_pageviews_gteq	24,104
Timeline: 0 → 12K → 89K → 103K → 112K → 119K → 124K/day.
Business impact: Buyer intent Slack reports silently not delivered to customers.
Fix: Restore the three filters in dimension filter definitions or update InteractionRecordCollection#execute_query.
Owner: BuyerIntent team. Jira: PE-850.

Also: RuntimeError: BuyerIntent query missing provider filter — 35,869 errors/week, same team, separate fix.

2. No health probes on 21 worker Deployments

Zero liveness/readiness probes on any background worker. A hung or deadlocked worker process will never be restarted. Pod stays Running indefinitely while doing nothing.

3. Redis/Memcached — all single-replica, no snapshots

Every ElastiCache cluster in production — including the cache.r6g.4xlarge sidekiq-redis — has numCacheNodes: 1, snapshotRetentionLimit: 0, azMode: single-az. AZ failure = lost sessions, lost cache, lost Sidekiq jobs, no recovery path.

4. No PodDisruptionBudgets for workers

PDBs exist on Rollouts (minAvailable: 3). Nothing protects the 21 worker Deployments. A node drain can take every replica of a worker down simultaneously.

5. client_max_body_size 4G in nginx

4GB request body limit on a public-facing app. Any client can hold connections open with a multi-gigabyte payload and exhaust nginx buffers. Dev nginx has 150M at server scope. Production's global 4G is indefensible.

6. Staging-1 dual cache conflict

ue-staging-1-cache-upbound.yaml and ue-staging-1-cache-valkey.yaml are both active in staging-1/kustomization.yaml, managing the same logical cache role. Pick one.

7. Rollout containers have no resource limits

rollout-resources-patch.yaml sets requests (cpu: 1, memory: 6Gi) but no limits. Web Rollout containers are unbounded. Workers have both. During traffic spikes, web pods can starve everything else on the node.

🟠 High Priority

8. Coralogix log bodies are opaque — structured JSON trapped (PE-849)

UE Sidekiq logs arrive as:

pid=1 tid=1kbgx WARN: {"context":"Job raised exception","job":{...}}
Coralogix sees the entire string as one opaque blob. error_class, error_message, error_backtrace, retry_count, job_id — all invisible to queries and alerts. You cannot filter by error class or group by queue in Coralogix today.
Fix: Two-step parsing rule — PARSE to strip pid=N tid=XXX LEVEL: prefix, then PARSE JSON FIELD to expand inner JSON.
Owner: PE (Aaron). Jira: PE-849.

9. HTTP 200 responses logged as errors — 19,600/week

MarketoApi::Client::ApiSuccess appears in the error stream. Messages are literally describe_lead - 200, fetch_leads - 200. Successful API calls recorded as TransactionError in New Relic. Pollutes dashboards, inflates error rates.
Fix: Don't raise on success, or add a New Relic ignore_error_filter for MarketoApi::Client::ApiSuccess.

10. Hardcoded country allowlist generating 22K constraint errors/week

Dry::Types::ConstraintError fires when buyer intent data comes from Nepal, Tunisia, Uzbekistan, Venezuela, Namibia, or 30 other real countries not in a hardcoded `90 country` allowlist. Each error message is ~2KB of country names. These aren't invalid countries — they're just not in the list.
Fix: Expand the list or convert from hard constraint to a warning/flag.

11. YAML deserialization errors — 8,542/week

Psych::DisallowedClass: ActiveSupport::HashWithIndifferentAccess (4,177) — Ruby 3.1+ safe YAML rejecting stale cached class formats
Psych::DisallowedClass: VersionedUploader (1,092) — same root cause
Psych::AnchorNotDefined (3,273) — malformed YAML with broken anchor refs, points to data corruption upstream
Fix: Add permitted classes to Psych allowlist; investigate anchor source.
12. Severity mapping broken in Coralogix

Sidekiq prefix includes WARN/INFO/ERROR but this doesn't map to Coralogix's severity field. Error-level job failures arrive tagged WARN. Coralogix severity-based alerting misses actual errors; severity == ERROR filters won't find Sidekiq job failures.

13. Missing partial for LLM/embed format — 8,939/week

ActionView::Template::Error: Missing partial web_style/js_embeds/_image_fallbacks fires on every request with format :embed or :llm_user. Systematic gap, not transient.
Fix: Create the partial at web_style/js_embeds/_image_fallbacks.

14. No pod anti-affinity or topology spread for workers

Nothing prevents all replicas of a worker landing on the same node. Single node failure = 100% of that worker gone. The web Rollouts have topology spread constraints. Workers have nothing.

15. nginx sidecar has no health probes

nginx container added via patch with zero health checks. Failed nginx process won't be detected or restarted. Pod appears healthy; all HTTP traffic silently dropped.

16. resource-subscriptions-worker missing -t 100 flag

Every other Sidekiq worker uses sidekiq -t 100. This one uses bare sidekiq. Jobs on that queue don't get the 100-second graceful shutdown window. Almost certainly an oversight.

17. S3 IAM actions too broad

Policy uses s3:Put* and s3:Delete* wildcards. s3:Put* grants PutBucketPolicy, PutBucketAcl, PutBucketVersioning — not just PutObject. Should be: s3:PutObject, s3:PutObjectAcl, s3:DeleteObject.

18. All production Redis clusters share one security group

sg-0ebff936db2709bf2 covers cache, session-redis, and sidekiq-redis. Different access rules become impossible. A misconfigured rule hits all three simultaneously.

19. Staging ingress has no SSL or Cloudflare whitelist

Production has SSL passthrough, Cloudflare IP allowlisting, HTTPS enforcement. Staging-1 has no ingress-patch.yaml at all.

🟡 Medium Priority

20. CsrfTokenError noise — 45,299/week

#1 web error. Concentrated on /question_metadata/log (23,644 of 45,299) — bots, crawlers, stale sessions posting without valid CSRF tokens. Almost certainly expected behavior misclassified as errors.
Fix: Set expected_errors in New Relic for this endpoint or exclude from CSRF checking.

21. Replica count rationale undocumented

whiz-worker: 10 replicas. salesforce-worker: 3. sidekiq: 24. No comments explain why. Right-sizing decisions are opaque.

22. Delete patches are orphan cleanup artifacts

Multiple delete-old-*-cachecluster-patch.yaml files remain across prod and both staging envs. Once confirmed deleted in AWS, clean them up.

23. Commented-out config in staging kustomization

cache-tag-patch.yaml and memcached-tag-patch.yaml references commented out in staging. Apply them or delete them.

24. nginx buffer settings differ 8x between prod and dev, unexplained

Production: proxy_buffers 8 16k (128KB/request)
Dev: proxy_buffers 16 64k (1MB/request)
Not documented. Masks buffering issues that only surface in production.

25. nginx has no structured logging

Both access_log /dev/stdout lines have no format specifier — nginx default combined format. Unstructured plain text going to Coralogix/CloudWatch. No JSON, no trace IDs, no upstream response time.

26. Network error baseline is high but chronic

~16K/day: Faraday::SSLError, Faraday::ConnectionFailed, SocketError, Socket::ResolutionError, Net::ReadTimeout. Steady, not growing. Noisy floor that makes real regressions harder to spot.
Fix: Group into a "network transient" bucket via New Relic error fingerprinting or expected_errors config.

🔵 Nice to Have

Structured JSON nginx logging — log_format json_combined escape=json with time, method, status, request_time, upstream_response_time, upstream_addr, request_id, user_agent. Immediately makes nginx logs queryable in Coralogix.
X-Request-ID passthrough in nginx — proxy_set_header X-Request-ID $request_id gives every request a traceable ID through nginx → Rails → logs without OpenTelemetry.
preStop hook for nginx graceful shutdown — sleep 5 preStop gives the load balancer time to drain before nginx stops accepting connections.
Exec-based health probes for workers — bundle exec sidekiqmon processes or a simple process check. Anything beats nothing.
Per-queue KEDA ScaledObjects — KEDA + a ScaledObject exist for main sidekiq. Extend to all 21 workers. Scale on queue depth instead of running fixed replicas 24/7.
Rate limiting on /api/ — limit_req_zone + limit_req on the API location block. Basic abuse protection, zero app changes.
Consolidate 4 memcached clusters — admin, api, my, www each have their own instance. A shared cluster with namespace key prefixes is simpler and cheaper.
Dev/staging cache alignment — Dev previews use Bitnami Helm charts; staging should use Upbound resources sized closer to production for realistic cache behavior testing.
high-capacity-slow-worker comment — RAILS_MAX_THREADS=1 is intentional per comment, but why is undocumented. One sentence would save someone from "fixing" it.
Clean up preview-test/kustomization.yaml — hardcoded to PR #31771 and a specific commit SHA. Either gitignore it or template it.
Multiline log recombination for ue namespace — Less critical since Sidekiq logs are mostly single-line JSON, but raw exception outputs from web pods would benefit.
Fix Slack::Web::Api::Errors::InvalidBlocks — 531/week, Slack notifications silently dropped due to malformed block payloads.
🚀 Would Be Amazing

1. Redis Multi-AZ for sidekiq-redis — This is the single highest-value infrastructure change. cache.r6g.4xlarge running single-AZ with no snapshots means a dead sidekiq-redis halts all background job processing. Enable automaticFailoverEnabled: true, numCacheClusters: 2. ~60s automatic failover.

2. Per-worker KEDA autoscaling — KEDA is already installed cluster-wide. ScaledObjects per worker queue means workers scale to near-zero off-hours and scale up under load. Significant cost + reliability win.

3. Coralogix alerting on error_class (after PE-849) — Once the parsing rule is in, alert on error_class directly from Coralogix. Catches errors that don't transit New Relic's APM agent. Dual-source validation against New Relic.

4. Dead queue monitoring — Sidekiq dead set currently has zero alerting. Jobs die after 25 retries and nobody knows. A Prometheus exporter tracking sidekiq_dead_size + a Coralogix alert on > 0 for 5 minutes catches silent failures automatically.

5. Night's Watch integration — Once logs are structured: detect new error classes appearing for the first time (like the QueryError on March 23 — would have caught it same day), correlate error spikes with ArgoCD deploy markers, auto-generate incident drafts on SLO breach.

6. Rollout promotion gating on SLOs, not just readiness — Current AnalysisTemplate checks /_readiness. Extend to query Coralogix for error rate during canary period. Abort if 5xx rate > 1%. Argo Rollouts supports Coralogix-backed analysis via the web provider.

7. NetworkPolicy enforcement — No NetworkPolicy resources exist. Workers that only need Redis + DB access could be locked to egress-only to those services. Blast radius reduction if a worker pod is compromised. Namespace labels and SG separation are already in place — NetworkPolicies complete the story.

8. Structured logging at the application level — The real long-term fix: configure UE's Sidekiq logger to output JSON directly (no pid=N tid=XXX LEVEL: prefix) with OTel trace/span IDs. Eliminates the need for Coralogix parsing rules entirely, enables automatic log-to-trace correlation, sets severity correctly at the source.

9. Ephemeral preview namespace TTL — Preview ApplicationSet creates a full stack per PR. If ArgoCD deletion breaks, preview namespaces linger indefinitely. A TTL annotation or cron-based cleanup on namespaces older than N days without active ArgoCD apps prevents resource leakage.

10. Error budget dashboard — Sidekiq error rate excluding known noise (MarketoApi 200s, network transients) = the "real" error rate. SLO tracking against a target (<1% real errors). Alert when breached. Currently this number doesn't exist — you only have the raw inflated rate.

Appendix A: Sidekiq Error Inventory (7 days)

#	Error Class	Count/Week	Category
1	BuyerIntent::Interaction::QueryError	559,947	🔴 Bug — missing filters
2	RuntimeError	37,039	Mixed (35K missing provider filter)
3	Faraday::SSLError	36,369	Network transient
4	Faraday::ConnectionFailed	32,323	Network transient
5	SocketError	23,153	Network transient
6	Dry::Types::ConstraintError	22,056	🔴 Data validation gap
7	MarketoApi::ApiError	19,994	Integration error
8	MarketoApi::Client::ApiSuccess	19,600	🔴 False error — 200 OK
9	Socket::ResolutionError	18,497	Network transient (DNS)
10	Dry::Initializer::Extensions::ConstraintError	10,552	Data validation gap
11	OAuth2::Error	10,106	Auth/token expiry
12	Psych::DisallowedClass	5,269	🔴 YAML compat bug
13	NoMethodError	4,732	Code bug
14	ActiveRecord::InvalidForeignKey	3,780	Data integrity
15	Net::ReadTimeout	3,320	Network transient
16	Psych::AnchorNotDefined	3,273	YAML corruption
17	Error (generic)	3,261	Unclassified
18	Restforce::NotFoundError	3,257	Salesforce data issue
19	Restforce::AuthenticationError	2,723	Auth/token expiry
20	CsvUploads::ProcessRowFailed	1,859	Data processing
21	ActiveRecord::Deadlocked	1,157	DB contention
22	Faraday::ClientError	1,153	Network/API
23	Copyleaks::CommandException	762	External API
24	Dry::Monads::UnwrapError	745	Code flow
—	25+ more classes <700/week	~6,000	Long tail
By category:

Category	Est. Weekly Count	% of Total
BuyerIntent filter bugs	~596K	71.5%
Network transient	~114K	13.7%
External API auth/errors	~36K	4.3%
Data validation (Dry::Types)	~33K	4.0%
False errors (MarketoApi 200s)	~20K	2.4%
YAML deserialization	~9K	1.0%
Code bugs (NoMethodError, NameError)	~7K	0.8%
Everything else	~19K	2.3%
Appendix B: Key File Inventory (Kubernetes)

File	Purpose
components/base/kustomization.yaml	Aggregates 21 workers + shared rails-app base
components/all-ue-workloads/kustomization.yaml	All workers at 0 replicas (env-specific scaling)
components/{worker}/kustomization.yaml	Per-worker DYNO env var + command args
environments/production/kustomization.yaml	Production orchestration: replicas, image, Upbound, patches
environments/production/resources-patch.yaml	Deployment limits: 2 CPU / 5Gi; requests: 1 CPU / 3Gi
environments/production/rollout-resources-patch.yaml	Rollout requests: 1 CPU / 6Gi (no limits — see Critical #7)
environments/production/nginx.conf	OpenResty: asset serving, S3 proxy, Lua error pages, Server-Timing
environments/production/nginx-sidecar-patch.yaml	Injects nginx into all Rollouts
environments/production/ingress-patch.yaml	SSL passthrough + Cloudflare IP allowlist
environments/production/ue-sidekiq-redis-upbound.yaml	r6g.4xlarge Redis — single-AZ, no snapshots (see Critical #3)
environments/production/iam-policy-patch.yaml	S3 access — broad Put*/Delete* (see High #17)
environments/development/staging-1/kustomization.yaml	Staging-1 — Upbound + Valkey conflict (see Critical #6)
environments/development/previews/kustomization.yaml	Full-stack PR preview with Helm Redis/Memcached/PostgreSQL
environments/development/preview-test/kustomization.yaml	Stale local test overlay hardcoded to PR #31771
Appendix C: NRQL Queries

-- Sidekiq error rate trend
SELECT percentage(count(*), WHERE error IS true) AS 'Error Rate %'
FROM Transaction WHERE appName = 'uberjuice Sidekiq'
SINCE 7 days ago TIMESERIES 1 day

-- Top error classes
SELECT count(*) FROM TransactionError
WHERE appName = 'uberjuice Sidekiq'
FACET error.class SINCE 7 days ago LIMIT 50

-- BuyerIntent QueryError onset (30-day view)
SELECT count(*) FROM TransactionError
WHERE appName = 'uberjuice Sidekiq'
AND error.class = 'BuyerIntent::Interaction::QueryError'
SINCE 30 days ago TIMESERIES 1 day

-- Missing dimension filter breakdown
SELECT count(*) FROM TransactionError
WHERE appName = 'uberjuice Sidekiq'
AND error.class = 'BuyerIntent::Interaction::QueryError'
FACET error.message SINCE 7 days ago

-- Network error baseline
SELECT count(*) FROM TransactionError
WHERE appName = 'uberjuice Sidekiq'
AND error.class IN ('Faraday::SSLError','Faraday::ConnectionFailed',
    'SocketError','Socket::ResolutionError','Net::ReadTimeout')
SINCE 7 days ago TIMESERIES 1 day
Appendix D: Coralogix DataPrime Queries

-- Find orphaned stack trace lines
source logs
| filter k8s.namespace.name == 'ue'
| filter $d.logRecord.body matches /^\s+(at |---)/
| groupby k8s.deployment.name agg count() as orphaned_lines
| orderby orphaned_lines desc

-- Severity distribution for Sidekiq workers
source logs
| filter k8s.namespace.name == 'ue'
| filter k8s.deployment.name ~ 'sidekiq'
| groupby $m.severity agg count() as log_count
| orderby log_count desc

-- Find trapped JSON payloads
source logs
| filter k8s.namespace.name == 'ue'
| filter $d.logRecord.body matches /^pid=\d+/
| filter $d.logRecord.body ~ 'error_class'
| last 1h
| limit 20