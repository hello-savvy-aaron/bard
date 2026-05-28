AWS Incident Response — Best Practices

> Synthesized from AWS Incident Response Playbook (NIST SP 800-61r2 aligned)

---

## Core Principles

- **Shared Responsibility**: AWS secures the cloud infrastructure; you secure what runs on it.
- **Proactive > Reactive**: Pre-configure monitoring, alarms, and WAF rules before an incident occurs.
- **Layer Defense**: CDN → Load Balancer → WAF → Auto Scaling → Shield. Each layer adds resilience.
- **Document Everything**: Every decision, metric, and action goes into the incident ticket in real time.

---

##  nPhase 1 — Detection & Evidence

### Confirm the Incident
- Raise an internal ticket immediately if one doesn't exist.
- Document user-facing impact (degraded service, full outage, slow responses).
- Rule out non-attack causes first:
  - Scheduled traffic spikes (sales events, launches)
  - Recent deployments (code, infra, config changes) — check CMDB

### Identify the Blast Radius
Check these metrics for anomalies vs. baseline:

| Service | Key Metrics to Check |
|---|---|
| **CloudFront** | Data transferred (HTTP/HTTPS), total request count, `4xxErrorRate`, `5xxErrorRate` |
| **ALB** | `HTTPCode_ELB_4xx_Count`, `HTTPCode_ELB_2xx_Count`, `ActiveConnectionCount`, `RequestCount`, `TargetResponseTime`, `ClientTLSNegotiationErrorCount` |
| **EC2** | CPU utilization, network utilization, disk I/O, memory (via CloudWatch Agent) |

### Gather Logs
- **Web server logs**: `/var/log/apache/access.log` (RHEL) or `/var/log/apache2/access.log` (Debian)
- **ALB access logs**: S3 bucket (configured at ALB level)
- **CloudFront access logs**: S3 bucket (configured at distribution level)
- Use **Amazon Athena** or equivalent to query logs at scale

### Identify Attack Signatures
Look for:
- Unusually high request rates in a short window
- Narrow or unexpected source IP ranges
- Unrecognized or malformed URL paths
- Unexpected HTTP verbs (e.g., GET where POST is expected)
- Abnormal POST/query parameters
- Spike in 2xx (flood), 4xx (credential stuffing/scraping), or 5xx (server overwhelmed) codes

### Communications
- Identify stakeholders from CMDB / risk register
- Open a war room (conference bridge or equivalent)
- Loop in: legal, PR, technical leads, developers
- If regulations require breach/incident reporting, notify the responsible personnel immediately

---

##  nPhase 2 — Containment

### Architecture Hardening Ladder

Work up this ladder until the application is fully protected:

```
Single EC2 (public)
    ↓ Add Load Balancer + Auto Scaling
EC2 behind ALB
    ↓ Add CloudFront distribution (ALB as origin)
ALB behind CloudFront   ← Target state for DDoS resilience
```

### Steps by Current State

**Single EC2 instance:**
1. Verify if the app supports horizontal scaling.
2. Create an AMI from the existing instance.
3. Spin up additional instances behind an ALB.
4. Update DNS to point to the ALB.
5. Lock EC2 security groups — allow inbound only from the ALB security group, not the public internet.

**EC2 behind ALB (no CloudFront):**
1. Confirm Auto Scaling is enabled; if not, create an Auto Scaling Group with a Launch Template.
2. Deploy a CloudFront distribution with the ALB as the origin.

**ALB behind CloudFront (already in place):**
1. Verify Auto Scaling is active across multiple AZs.
2. Lock ALB security groups to accept traffic only from CloudFront IP ranges.
   - Automate this with the [aws-cloudfront-samples](https://github.com/aws-samples/aws-cloudfront-samples) Lambda — it auto-updates ranges when AWS publishes changes.

---

##  nPhase 3 — Eradication (WAF)

### Verify WAF Coverage
- **CloudFront**: CloudFront console → Distribution → General tab → "AWS WAF Web ACL"
- **ALB**: EC2 console → Load Balancers → Select ALB → "Integrated services" tab

### WAF Rule Strategy (in priority order)

1. **AWS Managed Rules** — deploy immediately for known threat coverage (no custom config needed)
2. **AWS Marketplace Managed Rules** — third-party rulesets for specialized protection
3. **Custom Rules** — work with app developers for application-specific protections (expected params, allowed verbs, rate limits)

### If No WAF Exists
- Create a new Web ACL and associate it to the CloudFront distribution or ALB.
- Start with AWS Managed Rules — fastest path to coverage under active attack.

---

##  nPhase 4 — Recovery & Validation

### Confirm Mitigation Effectiveness
Compare pre- and post-mitigation metrics:

| Outcome | Status | Action |
|---|---|---|
| Request rate back to baseline, service available | ✅ Attack subsided | Continue monitoring |
| Request rate still elevated, service available | ⚠️ Partially mitigated | Monitor for attack vector pivot |
| Service still unavailable | ❌ Not mitigated | Return to  nPhase 1 — re-analyze logs, check for vector change |

### Post-Mitigation Monitoring Checklist
- [ ] CloudWatch alarms still active and healthy
- [ ] WAF rule counts and block metrics visible in console
- [ ] Error rates returning to baseline
- [ ] No new anomalous traffic patterns emerging

---

##  nPhase 5 — Post-Incident (Sharpen the Saw)

1. **Retrospective**: Review with all key stakeholders — what worked, what didn't.
2. **Document lessons learned**: Attack vector, effective mitigations, gaps identified, misconfigurations found.
3. **Update CMDB**: Store artifacts under both the affected application and the DDoS response process entries.
4. **Update risk register**: Add any new threat/vulnerability combinations discovered.
5. **Implement config changes**: If new infra or app changes are needed to prevent recurrence, track and execute them as formal change activities.

---

## Pre-Incident Preparation Checklist

These should be in place **before** an attack occurs:

- [ ] CloudWatch alarms configured for all key metrics (CloudFront, ALB, EC2)
- [ ] ALB and CloudFront access logs shipping to S3 (with Athena configured for querying)
- [ ] CloudWatch Agent installed on EC2 instances for memory metrics
- [ ] WAF Web ACL associated to CloudFront distribution and/or ALB
- [ ] AWS Shield Standard active (default); evaluate Shield Advanced for high-value workloads
- [ ] Auto Scaling configured with appropriate min/max thresholds
- [ ] Security groups locked: EC2 accepts traffic only from ALB, ALB accepts traffic only from CloudFront
- [ ] Lambda-based CloudFront IP range auto-updater deployed
- [ ] Incident ticket template and war room process documented
- [ ] Stakeholder contact list current in CMDB
- [ ] Playbook tested via Game Day exercise

---

## Quick Reference — Attack Vector → Mitigation Map

| Attack Type | Likely Signal | Primary Mitigation |
|---|---|---|
| HTTP Flood | Spike in `HTTPCode_ELB_2xx_Count`, `RequestCount` | WAF rate-based rules, CloudFront |
| Credential Stuffing | Spike in `4xx`, `ELBAuthFailure` | WAF rules, Bot Control managed rules |
| SYN Flood | High `ActiveConnectionCount`, EC2 CPU spike | AWS Shield, scale out via Auto Scaling |
| SSL Abuse | High `ClientTLSNegotiationErrorCount` | CloudFront (handles TLS termination), WAF |
| UDP Reflection | Network utilization spike at EC2 | AWS Shield Standard (covered by default) |
| App Layer (L7) Flood | `TargetResponseTime` increase, `5xx` spike | WAF custom/managed rules, scale out |

---

*References: [NIST SP 800-61r2](https://nvlpubs.nist.gov/nistpubs/SpecialPublications/NIST.SP.800-61r2.pdf) · [AWS Security Incident Response Guide](https://docs.aws.amazon.com/whitepapers/latest/aws-security-incident-response-guide/welcome.html) · [AWS DDoS Best Practices](https://docs.aws.amazon.com/whitepapers/latest/aws-best-practices-ddos-resiliency/aws-best-practices-ddos-resiliency.pdf)*
