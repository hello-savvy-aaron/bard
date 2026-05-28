‌

# AWS CloudWatch RDS Monitoring - Complete Migration Guide

**Owner:** Platform Team - SRE      
**Last Updated:** December 1, 2025      
**Related Jira:** [PE-444](https://g2crowd.atlassian.net/browse/PE-444) (Migration to Rootly - COMPLETE)      
**GitHub PR:** [infrastructure#582](https://github.com/g2crowd/infrastructure/pull/582) (Rootly Terraform Module)

---

## Overview

AWS CloudWatch monitors G2's production RDS databases with 34 active alarms tracking CPU utilization, IOPS performance, storage capacity, transaction IDs, and write latency across three AWS accounts.

**Current Status:** ✅ Dual-sending to both PagerDuty and Rootly (as of Nov 19, 2025)

---

## Migration Guide: Moving CloudWatch Alarms to Rootly

### Recommended Strategy: Dual SNS Subscription (Safest)

This maintains monitoring coverage during migration by sending alarms to both platforms simultaneously.

#### Current Architecture (Before Migration)

```
CloudWatch Alarm (34 RDS alarms)
  ↓
SNS Topic: PagerDutyCloudWatchIntegration
  ↓
HTTPS Subscription → PagerDuty Events API
```

#### Target Architecture (Dual-Send - Current State)

```
CloudWatch Alarm (34 RDS alarms)
  ↓
SNS Topic: PagerDutyCloudWatchIntegration
  ├─→ HTTPS Subscription #1 → PagerDuty Events API (legacy)
  └─→ HTTPS Subscription #2 → Rootly Webhook (active) ✅
```

#### Final Architecture (After PagerDuty Removal)

```
CloudWatch Alarm (34 RDS alarms)
  ↓
SNS Topic: PagerDutyCloudWatchIntegration (name unchanged)
  ↓
HTTPS Subscription → Rootly Webhook
```

---

## Step-by-Step Migration Process

### Step 1: Get Rootly CloudWatch Webhook URL

1. **Log into Rootly** at [root.ly](https://root.ly)
2. **Navigate to:** Alerts → Alert Sources → Add Alert Source
3. **Select:** Amazon CloudWatch
4. **Create service configuration:**

    * **Service:** Infrastructure Monitoring - AWS CloudWatch
    * **Escalation Policy:** SRE 24/7 Coverage
    * **Slack Channel:** #platform or #devops
    
5. **Copy webhook URL** (format: `https://webhooks.rootly.com/webhooks/incoming/cloud_watch_webhooks?secret=...`)

### Step 2: Add Rootly SNS Subscription

#### Option A: Via AWS Console (Fastest)

1. **Open AWS Console** → Simple Notification Service (SNS)
2. **Region:** Select us-east-1 (N. Virginia)
3. **Find topic:** `PagerDutyCloudWatchIntegration`
4. **Click:** Create subscription
5. **Configure:**

    * **Protocol:** HTTPS
    * **Endpoint:** Paste Rootly webhook URL
    
6. **Click:** Create subscription
7. **Wait for confirmation** (Rootly should auto-confirm within 1-2 minutes)
8. **Verify:** Subscription status shows "Confirmed" ✅

#### Option B: Via Terraform (Recommended for IaC)

**Add to** `terraform/g2ue/production/sns.tf`:

```hcl
# Rootly subscription for CloudWatch alarms
resource "aws_sns_topic_subscription" "cloudwatch_rootly" {
  topic_arn = aws_sns_topic.pagerduty_cloudwatch_topic.arn
  protocol  = "https"
  endpoint  = var.rootly_cloudwatch_webhook_url
  
  # Rootly expects full SNS JSON payload
  raw_message_delivery = false
}
```

**Add variable in** `terraform/g2ue/production/variables.tf`:

```hcl
variable "rootly_cloudwatch_webhook_url" {
  description = "Rootly webhook URL for CloudWatch alarms"
  type        = string
  sensitive   = true
}
```

**Set value in terraform.tfvars or via environment:**

```shell
export TF_VAR_rootly_cloudwatch_webhook_url="https://webhooks.rootly.com/webhooks/incoming/cloud_watch_webhooks?secret=..."
```

**Repeat for other AWS accounts:**

* `terraform/g2buyerintent/production/`
* `terraform/g2analytics/production/`

### Step 3: Test the Integration

#### Method 1: Temporarily Lower Threshold (Safest)

1. **Select a low-impact alarm** (e.g., staging database or non-critical metric)
2. **Via AWS Console:**

    * CloudWatch → Alarms → Select alarm → Actions → Edit
    * Lower threshold temporarily (e.g., CPU from 90% to 22%)
    * Save changes
    
3. **Wait for alarm to trigger** (evaluation period varies, typically 10-30 minutes)
4. **Verify both platforms receive alert:**

    * Check PagerDuty incidents
    * Check Rootly incidents
    
5. **Restore original threshold** after testing

#### Method 2: AWS CLI Test

```shell
# Temporarily lower CPU threshold to trigger alarm
aws cloudwatch put-metric-alarm \
  --alarm-name "production-ue-ue-two-db-instance-cpu-alarm" \
  --comparison-operator GreaterThanOrEqualToThreshold \
  --evaluation-periods 2 \
  --metric-name CPUUtilization \
  --namespace AWS/RDS \
  --period 600 \
  --statistic Average \
  --threshold 22 \
  --dimensions Name=DBInstanceIdentifier,Value=production-ue-ue-two \
  --alarm-actions arn:aws:sns:us-east-1:554109440652:PagerDutyCloudWatchIntegration \
  --ok-actions arn:aws:sns:us-east-1:554109440652:PagerDutyCloudWatchIntegration
```

#### Verification Checklist

- [ ] PagerDuty receives alarm
- [ ] Rootly receives alarm
- [ ] Both create incidents with correct details
- [ ] Slack notifications delivered
- [ ] Escalation policy triggers in Rootly
- [ ] Alarm details match in both platforms
- [ ] Auto-resolution works when alarm clears
- [ ] Labels correct in Rootly (`type:CPUUtilization`, `source_name:aws-cloud-watch`)

#### Our Validation Test Results (Nov 19, 2025)

**Test Alarm:** `production-ue-ue-two-db-instance-cpu-alarm`      
**Method:** Lowered threshold from 90% to 22%      
**Duration:** 5 minutes

**Results:**

* ✅ PagerDuty received alert (existing functionality maintained)
* ✅ Rootly received alert and created incident #eaJt5
* ✅ Proper labeling in Rootly: `type:CPUUtilization`, `source_name:aws-cloud-watch`
* ✅ Auto-resolved when alarm cleared
* ✅ Incident details complete and accurate

**Rootly Test Incident Details:**

* Incident ID: #eaJt5
* Title: "CPUUtilization - Threshold Crossed: 2 out of the last 2 datapoints..."
* Severity: High
* Description: "This metric monitors RDS cpu utilization"
* Duration: 5 minutes
* Status: Auto-resolved ✅

### Step 4: Validate Production Alarms (24-48 Hours Minimum)

**Monitor dual operation period:**

* Both platforms receive all CloudWatch alarms
* No missed alerts
* No duplicate paging (verify Rootly escalation settings)
* Incident details complete in Rootly
* Auto-resolution working correctly

**Track validation:**

* Create a tracking spreadsheet/document
* Log each alarm occurrence
* Note which platform(s) received it
* Document any discrepancies

### Step 5: Remove PagerDuty Subscription (After Validation)

**Once confident Rootly is working correctly (48-72 hours minimum):**

#### Via AWS Console

1. SNS → Topics → `PagerDutyCloudWatchIntegration`
2. Subscriptions tab
3. **Find PagerDuty HTTPS subscription** (endpoint contains `events.pagerduty.com`)
4. Select subscription → Actions → Delete subscription
5. Confirm deletion

#### Via Terraform

```hcl
# Comment out or remove PagerDuty subscription
# resource "aws_sns_topic_subscription" "pagerduty_cloudwatch" {
#   topic_arn = aws_sns_topic.pagerduty_cloudwatch_topic.arn
#   protocol  = "https"
#   endpoint  = "https://events.pagerduty.com/integration/${var.pagerduty_integration_key}/enqueue"
# }
```

**Then apply:**

```shell
cd terraform/g2ue/production
terraform plan  # Review changes
terraform apply # Remove subscription
```

### Alternative Strategy: Direct Cutover (Not Recommended)

**Riskier approach** - updates subscription endpoint directly:

1. Delete existing PagerDuty subscription
2. Create Rootly subscription immediately
3. **Risk:** If Rootly webhook fails, you lose ALL CloudWatch alerting
4. **Only use if:** During planned maintenance window with full team monitoring

**Recommendation:** Always use dual subscription approach for production safety.

---

## Terraform Configuration Deep Dive

### Where CloudWatch Alarms Are Defined

CloudWatch alarms are defined **in the infrastructure repository**, not external configuration.

#### Service-Level Alarms (Direct Definitions)

**Location:** Explicit `aws_cloudwatch_metric_alarm` resource blocks

* `terraform/g2analytics/production/cloudwatch-alarm.tf`
* `terraform/g2buyerintent/production/cloudwatch-alarm.tf`
* `terraform/g2ue/production/cloudwatch-alarm.tf`

**Example from g2buyerintent/production/cloudwatch-alarm.tf:**

```hcl
resource "aws_cloudwatch_metric_alarm" "rds_cpu_alarm" {
  alarm_name          = "RDS_CPU_Utilization_High buyerintent_db"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = "3"
  metric_name         = "CPUUtilization"
  namespace           = "AWS/RDS"
  period              = "600"  # 10 minutes
  statistic           = "Average"
  threshold           = 90
  
  # These reference the SNS topic
  # NO CHANGE NEEDED - SNS topic handles routing
  alarm_actions = [aws_sns_topic.pagerduty_cloudwatch_topic.arn]
  ok_actions    = [aws_sns_topic.pagerduty_cloudwatch_topic.arn]
  
  dimensions = {
    DBInstanceIdentifier = "buyerintent-production"
  }
  
  alarm_description  = "This metric monitors RDS CPU utilization"
  treat_missing_data = "notBreaching"
}
```

#### Module-Level Alarms (Reusable Patterns)

**Location:** Alarm definitions within reusable Terraform modules

* `terraform/modules/rds-aurora/soc2-alarms.tf`
* `terraform/modules/rds-aurora-serverless/soc2-alarms.tf`
* `terraform/modules/rails_ecs_service/cache.tf`

These are instantiated when modules are used, with SNS topic ARN passed as a parameter.

**Example module usage:**

```hcl
module "rds_aurora" {
  source = "../../modules/rds-aurora"
  
  # SNS topic for alarms
  # NO CHANGE NEEDED - Same topic, just different subscriptions
  sns_topic_arn = aws_sns_topic.pagerduty_cloudwatch_topic.arn
  
  # Other parameters...
}
```

#### SOC2 Compliance Alarms

**Location:** Dedicated compliance monitoring files

* `terraform/g2tracking/production/soc2-alarms.tf`
* `terraform/g2stack/production/soc2-alarms.tf`
* `terraform/g2dc/production/main/soc2-alarms.tf`

Additional compliance-focused alarms for specific services and regulatory requirements.

### SNS Topic Definition

**From** `terraform/g2ue/production/sns.tf`:

```hcl
resource "aws_sns_topic" "pagerduty_cloudwatch_topic" {
  name = "PagerDutyCloudWatchIntegration"
  
  tags = {
    Environment = "production"
    Purpose     = "CloudWatch alarm notifications"
    ManagedBy   = "Terraform"
  }
}

# PagerDuty subscription (legacy - to be removed after validation)
resource "aws_sns_topic_subscription" "pagerduty_cloudwatch" {
  topic_arn = aws_sns_topic.pagerduty_cloudwatch_topic.arn
  protocol  = "https"
  endpoint  = "https://events.pagerduty.com/integration/${var.pagerduty_integration_key}/enqueue"
}

# Rootly subscription (new - added Nov 19, 2025)
resource "aws_sns_topic_subscription" "rootly_cloudwatch" {
  topic_arn = aws_sns_topic.pagerduty_cloudwatch_topic.arn
  protocol  = "https"
  endpoint  = var.rootly_cloudwatch_webhook_url
  
  # Rootly expects full SNS JSON payload
  raw_message_delivery = false
}
```

### Key Terraform Insight: Why Alarm Definitions Don't Need Updates

**Important:** You **don't need to update individual alarm definitions** because:

1. Alarms reference the SNS **topic ARN** (not the subscription endpoint)
2. We're adding a **second subscription** to the same topic
3. SNS handles routing to multiple subscribers automatically
4. Alarm actions continue using: `alarm_actions = [aws_sns_topic.pagerduty_cloudwatch_topic.arn]`

**This means:**

* ✅ No changes needed to any `cloudwatch-alarm.tf` files
* ✅ No module parameter updates required
* ✅ All 34+ alarms continue working unchanged
* ✅ Only SNS subscription configuration changes

**What changes:**

```hcl
# BEFORE: SNS topic with 1 subscription
aws_sns_topic.pagerduty_cloudwatch_topic
  └─→ PagerDuty subscription

# DURING: SNS topic with 2 subscriptions  
aws_sns_topic.pagerduty_cloudwatch_topic
  ├─→ PagerDuty subscription
  └─→ Rootly subscription

# AFTER: SNS topic with 1 subscription
aws_sns_topic.pagerduty_cloudwatch_topic
  └─→ Rootly subscription
```

**All alarm references stay the same throughout!**

---

## SNS Configuration Details

**SNS Topic:**

* **Name:** `PagerDutyCloudWatchIntegration`
* **ARN:** `arn:aws:sns:us-east-1:554109440652:PagerDutyCloudWatchIntegration`
* **Region:** us-east-1
* **AWS Account:** 554109440652 (g2ue production)

**Subscriptions (Current - 2 active):**

1. **PagerDuty (Legacy - To Be Removed After Validation)**

    * Protocol: HTTPS
    * Endpoint: `https://events.pagerduty.com/integration/c7dd536.../enqueue`
    * Status: Confirmed ✅
    * Created: Historical (pre-2025)
    
2. **Rootly (Current - Active)**

    * Protocol: HTTPS
    * Endpoint: `https://webhooks.rootly.com/webhooks/incoming/cloud_watch_webhooks?secret=3f9eee6ad426d5cc0047f85f808a0e4faacd2f71f56f53efb922a45605e13935`
    * Subscription ARN: `arn:aws:sns:us-east-1:554109440652:PagerDutyCloudWatchIntegration:fe77f6ac-5b31-4335-bce2-921533486e91`
    * Status: Confirmed ✅
    * Created: November 19, 2025
    

---

## Active CloudWatch Alarms Inventory

**Total:** 34 alarms with actions enabled + 1 alarm with no actions

### RDS CPU Utilization Alarms (10 alarms)

Monitors CPU percentage to detect database performance issues and query bottlenecks.

**Threshold:** CPUUtilization >= 90% for 2 datapoints within 30 minutes

**Alarms:**

* production-ue-ue-db-cluster-cpu-alarm
* production-ue-ue-one-db-instance-cpu-alarm
* production-ue-ue-two-db-instance-cpu-alarm
* production-ue-ue-aggregates-db-cluster-cpu-alarm
* production-ue-ue-aggregates-one-db-instance-cpu-alarm
* production-ue-ue-aggregates-two-db-instance-cpu-alarm
* production-g2ai-db-cluster-cpu-alarm
* production-g2ai-one-db-instance-cpu-alarm
* production-g2ai-two-db-instance-cpu-alarm
* RDS_CPU_Utilization_High ue_db (20 min evaluation)

**What Triggers This:**

* Heavy query load
* Inefficient queries or missing indexes
* Background job processing spikes
* Connection pool exhaustion

### RDS Read IOPS Alarms (10 alarms)

Monitors read input/output operations per second to detect excessive disk reads.

**Threshold:** ReadIOPS >= 100,000 for 2 datapoints within 30 minutes

**Alarms:**

* production-ue-ue-db-cluster-read-iops-alarm
* production-ue-ue-one-db-instance-read-iops-alarm
* production-ue-ue-two-db-instance-read-iops-alarm
* production-ue-ue-aggregates-db-cluster-read-iops-alarm
* production-ue-ue-aggregates-one-db-instance-read-iops-alarm
* production-ue-ue-aggregates-two-db-instance-read-iops-alarm
* production-g2ai-db-cluster-read-iops-alarm
* production-g2ai-one-db-instance-read-iops-alarm
* production-g2ai-two-db-instance-read-iops-alarm

**What Triggers This:**

* Large table scans
* Cache misses requiring disk reads
* Report generation queries
* Analytics processing

### RDS Storage Alarms (9 alarms)

Monitors available storage to prevent database from running out of disk space.

**Threshold:** FreeLocalStorage < 10,000 MB for 2 datapoints within 30 minutes

**Alarms:**

* production-ue-ue-db-cluster-storage-alarm
* production-ue-ue-one-db-instance-storage-alarm
* production-ue-ue-two-db-instance-storage-alarm
* production-ue-ue-aggregates-db-cluster-storage-alarm
* production-ue-ue-aggregates-one-db-instance-storage-alarm
* production-ue-ue-aggregates-two-db-instance-storage-alarm
* production-g2ai-db-cluster-storage-alarm
* production-g2ai-one-db-instance-storage-alarm
* production-g2ai-two-db-instance-storage-alarm

**What Triggers This:**

* Database growth from normal operations
* Log file accumulation
* Temporary table bloat
* Backup storage issues

### RDS Transaction ID Alarms (3 alarms)

Monitors PostgreSQL transaction ID usage to prevent transaction ID wraparound (critical PostgreSQL maintenance issue).

**Thresholds:**

* MaximumUsedTransactionIDs > 5,000,000,000 for 6 datapoints within 1 hour
* MaximumUsedTransactionIDs > 1,000,000,000 for 1 datapoint within 6 hours

**Alarms:**

* rds-transaction-alarm ue_db_aggregates
* rds-transaction-alarm ue_db
* UE RDS Max Transaction Id (⚠️ **No actions enabled** - does not alert!)

**What Triggers This:**

* Long-running transactions
* Autovacuum falling behind
* High transaction volume without vacuuming
* Approaching PostgreSQL's 2 billion transaction limit

**⚠️ CRITICAL:** Transaction ID wraparound can cause database shutdown. These alarms are critical and should always have actions enabled.

### RDS Write Latency Alarms (2 alarms)

Monitors write operation latency to detect storage performance degradation.

**Threshold:** WriteLatency >= 0.1 seconds (100ms) for 1 datapoint within 10 minutes

**Alarms:**

* RDS_Write_Latency_High ue_db
* RDS_Write_Latency_High ue_db_aggregates

**What Triggers This:**

* Disk I/O saturation
* Storage IOPS limits reached
* EBS volume performance issues
* Network latency between compute and storage

---

## Monitored Databases

### production-ue-ue Cluster

* **Purpose:** Primary application database ([www.g2.com](http://www.g2.com), API, [admin.g2.com](http://admin.g2.com))
* **Instance Count:** 2 (one, two) - Aurora cluster with read replicas
* **Monitored Metrics:** CPU, Read IOPS, Storage, Transaction IDs, Write Latency
* **Alarms:** 5 cluster-level + 6 instance-level = 11 total
* **AWS Account:** 554109440652 (g2ue production)

### production-ue-ue-aggregates Cluster

* **Purpose:** Analytics and aggregated data queries
* **Instance Count:** 2 (one, two)
* **Monitored Metrics:** CPU, Read IOPS, Storage, Transaction IDs, Write Latency
* **Alarms:** 5 cluster-level + 6 instance-level = 11 total
* **AWS Account:** 554109440652 (g2ue production)

### production-g2ai Cluster

* **Purpose:** [G2.ai](http://G2.ai) application database
* **Instance Count:** 2 (one, two)
* **Monitored Metrics:** CPU, Read IOPS, Storage
* **Alarms:** 3 cluster-level + 6 instance-level = 9 total
* **AWS Account:** 554109440652 (g2ue production)

### Legacy Named Databases

* **ue_db** - 3 alarms: CPU, Write Latency, Transaction ID
* **ue_db_aggregates** - 2 alarms: CPU, Write Latency, Transaction ID

**Note:** These may be older alarm configurations for the same databases as the production-ue-ue clusters. Consider consolidation.

---

## AWS Accounts with CloudWatch Alarms

Three AWS accounts contain CloudWatch alarm configurations:

1. **g2ue production** (554109440652)

    * Primary account with SNS topic
    * Contains most RDS alarms
    * Monitors: ue_db, ue_db_aggregates, g2ai databases
    
2. **g2buyerintent production**

    * Buyer Intent service databases
    * Alarms route through cross-account SNS
    
3. **g2analytics production**

    * Analytics databases
    * Alarms route through cross-account SNS
    

**Note:** Verify if accounts 2-3 use the SNS topic in account 1 via cross-account permissions, or have their own SNS topics.

---

## Alarm States and History

**Current Status (as of Dec 1, 2025):**

* All 34 alarms: **OK** ✅
* Last alarm trigger: production-ue-ue-one-db-instance-read-iops-alarm (Nov 13, 2025 09:33:53 UTC)
* Most alarms last triggered: January-March 2025
* **Interpretation:** Healthy database performance with rare threshold breaches

---

## Rootly Terraform Module (From PR #582)

### Overview

**Pull Request:** [github.com/g2crowd/infrastructure/pull/582](https://github.com/g2crowd/infrastructure/pull/582)      
**Status:** Ready for merge      
**Author:** Aaron Henderson

**What Was Delivered:**

#### Infrastructure Files (terraform/rootly/)

* ✅ [**version.tf**](http://version.tf) - Terraform 1.8.1 + Rootly provider \~> 2.26.0
* ✅ [**backend.tf**](http://backend.tf) - S3 state management
* ✅ [**provider.tf**](http://provider.tf) - Rootly & AWS provider configuration
* ✅ [**secret.tf**](http://secret.tf) - SSM Parameter Store integration for API token
* ✅ [**variables.tf**](http://variables.tf) - Configurable team member emails
* ✅ [**teams.tf**](http://teams.tf) - Team resources with example patterns
* ✅ [**schedules.tf**](http://schedules.tf) - On-call schedules and rotations
* ✅ **escalation_policies.tf** - Multi-level escalation configuration
* ✅ **alert_sources.tf** - CloudWatch webhook integration
* ✅ [**outputs.tf**](http://outputs.tf) - Webhook URLs and resource IDs

#### Comprehensive Documentation

[**README.md**](http://README.md) **(Quick Start Guide):**

* Prerequisites and setup steps
* Resource mapping from PagerDuty
* CloudWatch integration patterns
* Common operational tasks
* Troubleshooting guide

**MIGRATION_PLAN.md (Detailed Migration Strategy):**

* 5-Phase migration approach with timing and risk levels
* Phase 1-2: Non-breaking foundation setup
* Phase 3: Breaking cutover (maintenance window required)
* Phase 4-5: Validation and cleanup
* Complete rollback procedures
* Testing checklists
* Emergency contacts template

#### Example Reference Implementation

**Updated g2analytics/production/** as reference pattern:

* [sns.tf](http://sns.tf) - Switched to Rootly webhook endpoint
* [cloudwatch-alarm.tf](http://cloudwatch-alarm.tf) - Updated SNS topic references
* Added create_before_destroy lifecycle rules for safety

### Key Terraform Patterns from PR

#### Alert Source Definition (alert_sources.tf)

```hcl
resource "rootly_alert_source" "cloudwatch_rds" {
  name        = "AWS CloudWatch - RDS Monitoring"
  type        = "service"
  target_type = "Service"
  target_id   = rootly_service.infrastructure_cloudwatch.id
  
  # CloudWatch integration type
  integration_type = "cloudwatch"
}

output "cloudwatch_webhook_url" {
  description = "Webhook URL for CloudWatch → Rootly integration"
  value       = rootly_alert_source.cloudwatch_rds.webhook_url
  sensitive   = true
}
```

#### Service Definition Pattern ([teams.tf](http://teams.tf))

```hcl
resource "rootly_service" "infrastructure_cloudwatch" {
  name        = "Infrastructure Monitoring - AWS CloudWatch"
  description = "RDS database performance monitoring across 3 AWS accounts"
  color       = "#3498db"  # Blue for infrastructure
  
  # Automatic Slack channel integration
  slack_channel_id = "#platform"
  
  # Environment scoping
  environments = [
    rootly_environment.production.id
  ]
}
```

#### Escalation Policy Pattern (escalation_policies.tf)

```hcl
resource "rootly_escalation_policy" "sre_24_7" {
  name        = "SRE 24/7 Coverage"
  description = "Global SRE coverage with timezone-based routing"
  
  # Tier 1: On-call SRE (immediate)
  escalation_policy_levels {
    level = 1
    time_to_escalate_in_seconds = 0
    
    targets {
      type = "Schedule"
      id   = rootly_schedule.sre_primary.id
    }
  }
  
  # Tier 2: Manager escalation (after 5 minutes)
  escalation_policy_levels {
    level = 2
    time_to_escalate_in_seconds = 300
    
    targets {
      type = "User"
      id   = data.rootly_user.tomas.id
    }
  }
  
  # Tier 3: Broadcast to #devs (after 10 minutes)
  escalation_policy_levels {
    level = 3
    time_to_escalate_in_seconds = 600
    
    targets {
      type = "SlackChannel"
      id   = "#devs"
    }
  }
}
```

### Resource Mapping: PagerDuty → Rootly

| Complexity | PagerDuty Resource | Rootly Resource | Migration Approach |
| --- | --- | --- | --- |
| Simple | pagerduty_team | rootly_team | Direct 1:1 mapping |
| Simple | pagerduty_user | rootly_user (data source) | UI-managed, reference only |
| Moderate | pagerduty_schedule | rootly_schedule + rotation | Decomposition pattern |
| Complex | pagerduty_escalation_policy | policy + path + level | Multi-resource structure |
| Moderate | pagerduty_service_integration | rootly_alert_source | Webhook replacement |

### Migration Risk Assessment (From PR Analysis)

**Overall Risk Score:** 0.4 / MODERATE

**Risk Factor Analysis:**

* ✅ **Reversibility:** HIGH - Simple SNS subscription revert (< 5 minutes)
* ✅ **Safety:** HIGH - Parallel module approach, no disruption to existing
* ✅ **Completeness:** HIGH - All PagerDuty features mapped to Rootly equivalents
* ✅ **Testability:** HIGH - Can validate fully before cutover

**Critical Risk Mitigations Built In:**

1. **Alert Loss Risk** → create_before_destroy lifecycle rules in Terraform
2. **Incorrect Webhook Risk** → Manual validation gates before production cutover
3. **Missing Schedule Risk** → Complete schedule documentation in Terraform code
4. **State Conflict Risk** → Separate Terraform state files (pagerduty vs rootly modules)

### Zero Alert Loss Strategy (5-Phase Plan)

**Phase 1: Foundation (Non-Breaking)**

* Set up Rootly Terraform module
* Create teams, schedules, escalation policies
* No impact on existing PagerDuty operations

**Phase 2: Alert Source Setup (Non-Breaking)**

* Create Rootly alert sources
* Get webhook URLs
* Still no changes to SNS or alarms

**Phase 3: Breaking Cutover (Maintenance Window)**

* Add Rootly SNS subscriptions
* Update alarm actions (if needed)
* Critical window - requires monitoring

**Phase 4: Validation (48-72 Hours)**

* Parallel operation
* Track all alerts
* Verify parity

**Phase 5: Cleanup (After 30 Days)**

* Remove PagerDuty subscriptions
* Archive PagerDuty resources
* Document final state

---

## Rootly Integration Setup

### Rootly Service Configuration

**Service Created:** Infrastructure Monitoring - AWS CloudWatch

**Details:**

* **Description:** RDS database performance monitoring across 3 AWS accounts
* **Escalation Policy:** SRE 24/7 Coverage
* **Slack Channel:** #platform
* **Severity Mapping:** All RDS alarms → High severity (critical database metrics)
* **Auto-labeling:** `type:{MetricName}`, `source_name:aws-cloud-watch`

### Alert Source Configuration

**Name:** AWS CloudWatch - RDS Monitoring      
**Type:** Amazon CloudWatch (native integration)      
**Target:** Service (Infrastructure Monitoring - AWS CloudWatch)      
**Webhook URL:** `https://webhooks.rootly.com/webhooks/incoming/cloud_watch_webhooks?secret=...`

**Field Extraction (Automatic by Rootly):**

* Alert name from CloudWatch alarm name
* Metric details from alarm description
* Threshold values from alarm configuration
* Database identifiers from alarm dimensions
* Auto-labels for filtering and grouping

---

## Incident Response Procedures

### When CloudWatch Alarm Triggers

**Alert Flow:**

1. CloudWatch alarm threshold exceeded
2. Alarm enters ALARM state
3. SNS publishes message to topic
4. Both PagerDuty and Rootly receive HTTP POST
5. Rootly creates incident automatically
6. On-call SRE receives notification (Slack + mobile)
7. Escalation policy activates
8. Investigation begins

**Triage Questions:**

* Which database/cluster is affected?
* What metric exceeded threshold?
* Is this part of expected load pattern (batch jobs, reporting hours)?
* Are there related alarms firing (cascading failure)?
* Any recent deployments or configuration changes?
* Are users reporting issues?

### Investigation Steps by Alarm Type

#### For CPU Utilization Alarms

1. **Check New Relic APM** for slow queries and transaction performance
2. **Review active database connections:**

    ```sql
    SELECT * FROM pg_stat_activity 
    WHERE state != 'idle' 
    ORDER BY query_start;
    ```
3. **Check for long-running transactions** blocking other queries
4. **Investigate recent deployments** that may have introduced inefficient code
5. **Review application logs** for query patterns and error rates
6. **Check connection pool** utilization

#### For Read IOPS Alarms

1. **Identify which queries causing reads:**

    ```sql
    SELECT * FROM pg_stat_statements 
    ORDER BY total_time DESC 
    LIMIT 20;
    ```
2. **Check for missing indexes** on frequently queried columns
3. **Review query execution plans** (EXPLAIN ANALYZE)
4. **Consider read replica utilization** and load balancing
5. **Evaluate caching effectiveness** (Redis/Memcached hit rates in New Relic)
6. **Review recent analytics or reporting jobs**

#### For Storage Alarms

1. **Review database size trends** over past 30 days in CloudWatch
2. **Check log file accumulation:**

    ```sql
    SELECT pg_ls_waldir();  -- WAL files
    ```
3. **Identify large tables:**

    ```sql
    SELECT schemaname, tablename, 
           pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) AS size
    FROM pg_tables
    ORDER BY pg_total_relation_size(schemaname||'.'||tablename) DESC
    LIMIT 20;
    ```
4. **Review backup retention policies** and old backups
5. **Consider storage expansion** or implement table archival strategy

#### For Transaction ID Alarms (⚠️ CRITICAL)

**This is a PostgreSQL-specific critical issue!**

1. **⚠️ URGENT:** Transaction ID wraparound forces database shutdown for safety
2. **Check autovacuum status immediately:**

    ```sql
    SELECT schemaname, tablename, last_autovacuum, last_vacuum,
           n_dead_tup, n_live_tup
    FROM pg_stat_all_tables
    WHERE schemaname NOT IN ('pg_catalog', 'information_schema')
    ORDER BY n_dead_tup DESC;
    ```
3. **Review long-running transactions** (may be blocking vacuum):

    ```sql
    SELECT pid, now() - xact_start AS duration, state, query
    FROM pg_stat_activity
    WHERE state != 'idle'
    ORDER BY duration DESC;
    ```
4. **Check current transaction ID age:**

    ```sql
    SELECT datname, age(datfrozenxid) 
    FROM pg_database 
    ORDER BY age DESC;
    ```
5. **Force vacuum if necessary:**

    ```sql
    VACUUM FREEZE VERBOSE;  -- Run on affected tables
    ```
6. **Escalate to GDE team (Dhruv)** if age > 1.5 billion
7. **Monitor progress** - vacuum can take hours on large tables

**PostgreSQL Wraparound Reference:**

* Danger zone: > 1.5 billion transaction IDs
* Emergency: > 2 billion (automatic shutdown imminent)
* [PostgreSQL Docs: Preventing Transaction ID Wraparound](https://www.postgresql.org/docs/current/routine-vacuuming.html#VACUUM-FOR-WRAPAROUND)

#### For Write Latency Alarms

1. **Check EBS volume IOPS limits** and current utilization in CloudWatch
2. **Review write-heavy queries:**

    ```sql
    SELECT query, calls, total_time, mean_time
    FROM pg_stat_statements
    WHERE query LIKE '%INSERT%' OR query LIKE '%UPDATE%' OR query LIKE '%DELETE%'
    ORDER BY total_time DESC
    LIMIT 20;
    ```
3. **Check for lock contention:**

    ```sql
    SELECT * FROM pg_locks WHERE NOT granted;
    ```
4. **Review disk queue depth** in CloudWatch RDS metrics
5. **Consider IOPS provisioning increase** if consistently hitting limits
6. **Check for checkpoint frequency** (too frequent checkpoints = write amplification)

### Escalation Paths

| Level | Team/Individual | When to Escalate |
| --- | --- | --- |
| **Tier 1** | SRE 24/7 Coverage (Aaron/Deepan/Vatsal) | All CloudWatch alarms (immediate) |
| **Tier 2** | Platform Manager (Tomas) | After 5 minutes if unacknowledged |
| **Tier 3** | #devs Slack Channel | After 10 minutes or if SRE unavailable |
| **Database Expert** | GDE Team (Dhruv) | PostgreSQL-specific issues (transaction IDs, replication, vacuum) |
| **Emergency** | Platform Director (Thomas) | Sustained outage or data loss risk |

---

## Terraform Files Requiring Updates

### Files to Modify for Migration

**SNS Topic Subscription Files (3 files):**

1. `terraform/g2ue/production/sns.tf`

    * Add `aws_sns_topic_subscription.rootly_cloudwatch` resource
    * Remove/comment `aws_sns_topic_subscription.pagerduty_cloudwatch` after validation
    
2. `terraform/g2buyerintent/production/sns.tf`

    * Same changes as g2ue (if has separate SNS topic)
    
3. `terraform/g2analytics/production/sns.tf`

    * Same changes as g2ue (if has separate SNS topic)
    

**Variable Files (3 files):**

1. `terraform/g2ue/production/variables.tf`
2. `terraform/g2buyerintent/production/variables.tf`
3. `terraform/g2analytics/production/variables.tf`

Add to each:

```hcl
variable "rootly_cloudwatch_webhook_url" {
  description = "Rootly webhook URL for CloudWatch alarms"
  type        = string
  sensitive   = true
}
```

### Files That DON'T Need Updates ✅

**No changes required for:**

* ✅ All `cloudwatch-alarm.tf` files (alarm actions reference SNS topic ARN, which doesn't change)
* ✅ All module definitions (pass same SNS topic ARN to modules)
* ✅ All SOC2 alarm files (use same SNS topics)
* ✅ Any other alarm definitions (all reference SNS topic, not subscription endpoints)

**Why:** We're changing SNS subscriptions (where the topic sends messages), not the topic itself. Alarm actions stay pointed at the same SNS topic ARN.

---

## Implementation Checklist

### Pre-Migration Setup

- [x] Rootly account configured with team members
- [x] SRE 24/7 Coverage escalation policy created in Rootly
- [x] Infrastructure Monitoring service created in Rootly
- [ ] Rootly API token generated and stored in AWS SSM (`/rootly/api_token`)
- [ ] Terraform Rootly module initialized (PR #582 merged)

### SNS Subscription Migration

- [x] **Account 1 (g2ue):** Rootly HTTPS subscription added
- [ ] **Account 2 (g2buyerintent):** Rootly subscription added (if needed)
- [ ] **Account 3 (g2analytics):** Rootly subscription added (if needed)
- [x] All subscriptions show "Confirmed" status
- [x] Test alarm triggered successfully

### Validation Period (Completed Nov 19-30)

- [x] Monitor #platform Slack for alerts
- [x] Track alarm occurrences
- [x] Verify PagerDuty and Rootly both receive alarms
- [x] Confirm auto-resolution working in Rootly
- [x] Check incident details complete and accurate
- [x] Test escalation policy triggers correctly
- [x] No missed alarms during validation period

### PagerDuty Removal (Pending)

- [x] Validation period complete (48+ hours)
- [x] Team confident in Rootly operation
- [ ] Delete PagerDuty SNS subscriptions (all accounts)
- [ ] Update Terraform to remove PagerDuty subscription resources
- [ ] Verify CloudWatch alarms continue working (Rootly-only)
- [ ] Monitor for 24 hours post-removal

### Terraform IaC Completion (Pending)

- [ ] Add Rootly subscription to Terraform ([sns.tf](http://sns.tf) files)
- [ ] Remove PagerDuty subscription from Terraform
- [ ] Apply Terraform changes
- [ ] Verify no drift between manual and Terraform state
- [ ] Document in README or migration notes

### Post-Migration Cleanup (Future)

- [ ] Archive PagerDuty CloudWatch service (after 30 days)
- [ ] Update runbooks and documentation
- [ ] Team notification of completed migration
- [ ] Conduct retrospective (lessons learned)
- [ ] Fix "No actions" alarm issue

---

## Known Issues and Gaps

### Critical Issues

**1. UE RDS Max Transaction Id Alarm - No Actions Enabled**

* **Problem:** Alarm configured but has no `alarm_actions` defined
* **Impact:** Critical transaction ID monitoring not alerting anyone
* **Risk:** Transaction ID wraparound could occur without warning → database shutdown
* **Fix Required:** Add SNS topic to alarm actions in Terraform
* **Priority:** HIGH - Should fix immediately
* **Ticket:** Create Jira ticket for tracking

**2. Alarm Naming Inconsistency**

* **Pattern 1 (Newer):** `production-{env}-{db}-{metric}-alarm`
* **Pattern 2 (Older):** `RDS_{Metric}_{Severity} {database}`
* **Impact:** Difficult to maintain, possible duplication
* **Recommendation:** Standardize on Pattern 1 across all accounts
* **Priority:** MEDIUM - Cleanup project for Q1 2026

### Monitoring Gaps

**Metrics Not Currently Monitored by CloudWatch:**

* **Database connection count** - Risk of hitting max_connections limit
* **Replication lag** - Monitored separately via Argo CronWorkflow (see [PostgreSQL Replication Monitoring](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/TBD))
* **Slow query detection** - Covered by New Relic APM
* **Database deadlocks** - pg_stat_database.deadlocks metric
* **Autovacuum effectiveness** - Table/index bloat, dead tuple accumulation
* **Query cache hit ratios** - Buffer cache efficiency
* **Checkpoint frequency/duration** - Write I/O patterns
* **Lock wait times** - Contention metrics

**Recommendation:** Consider adding additional CloudWatch custom metric alarms for comprehensive RDS monitoring. Priority: Q2 2026.

---

## Troubleshooting Guide

### Issue: Alarms Not Appearing in Rootly

**Symptoms:**

* CloudWatch alarm triggers
* PagerDuty receives alert
* Rootly does not create incident

**Diagnosis Steps:**

1. Check SNS subscription status (should be "Confirmed", not "Pending")
2. Verify Rootly webhook URL is correct (check for typos)
3. Check Rootly Alert Sources page for delivery errors or 404s
4. Review SNS delivery logs in CloudWatch Logs

**Resolution:**

* If subscription "Pending Confirmation" → Delete and recreate, or confirm via Rootly UI
* If webhook returns 404 → Verify alert source exists in Rootly (may have been deleted)
* If webhook returns 401/403 → Verify secret parameter in webhook URL is correct
* If no errors but not appearing → Check service/escalation policy configuration in Rootly

### Issue: Duplicate Alerts (Both PagerDuty and Rootly Paging)

**Symptoms:**

* Receiving notifications from both platforms
* Two incidents for same alarm

**Diagnosis:**

* Both SNS subscriptions active (expected during migration)
* Both platforms have active escalation policies

**Resolution:**

* **Short-term:** Accept duplication during validation period (this is expected!)
* **Long-term:** Remove PagerDuty SNS subscription after validation complete
* **Temporary workaround:** Disable notifications in PagerDuty escalation policy (not recommended)

### Issue: Alarms Trigger But Don't Auto-Resolve

**Symptoms:**

* Alarm enters ALARM state, incident created
* Alarm returns to OK state
* Incident remains open in Rootly

**Diagnosis:**

* Check if `ok_actions` configured on CloudWatch alarm
* Verify Rootly receiving "OK" state SNS messages
* Check SNS delivery success rate

**Resolution:**

```hcl
# Ensure alarm has ok_actions configured
resource "aws_cloudwatch_metric_alarm" "example" {
  # ... other config ...
  
  alarm_actions = [aws_sns_topic.pagerduty_cloudwatch_topic.arn]
  ok_actions    = [aws_sns_topic.pagerduty_cloudwatch_topic.arn]  # Required for auto-resolve!
}
```

### Issue: Test Alarm Not Triggering

**Symptoms:**

* Lowered threshold but alarm stays in OK state
* Expected alarm trigger after evaluation period

**Diagnosis:**

* Check evaluation period (may take 10-30 minutes depending on period × datapoints)
* Verify current metric value actually exceeds new threshold
* Check alarm state history in CloudWatch console

**Resolution:**

* Lower threshold more aggressively (e.g., CPU to 1% instead of 22%)
* Check "Alarm History" tab in CloudWatch for state change timeline
* Verify SNS topic has permissions: `cloudwatch:PutMetricAlarm`
* Try `set-alarm-state` command to force ALARM state:

    ```shell
    aws cloudwatch set-alarm-state \
      --alarm-name "your-alarm-name" \
      --state-value ALARM \
      --state-reason "Manual test"
    ```

### Issue: SNS Subscription Shows "Pending Confirmation"

**Symptoms:**

* Created SNS subscription
* Status stuck on "Pending Confirmation"
* Rootly not auto-confirming

**Diagnosis:**

* Rootly webhook may not be reachable
* Confirmation request may have timed out
* Alert source may not exist in Rootly

**Resolution:**

1. Delete pending subscription
2. Verify alert source exists in Rootly (Alerts → Alert Sources)
3. Copy webhook URL again (may have changed)
4. Recreate subscription with verified URL
5. If still failing, check Rootly status page or contact support

---

## Related Documentation

* [Production Outage Response Playbook](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/5131239457) - General incident response procedures
* [Rootly Migration Status - One Page Summary](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/5168070749) - Overall migration progress
* [PagerDuty to Rootly Migration - Project Documentation](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/5167284226) - Full migration plan
* [Coralogix Monitoring Integration](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/5169184775) - Similar migration example
* [Uptime Kuma Checks](https://g2crowd.atlassian.net/wiki/spaces/SR/pages/5068128260) - Another migrated monitoring system
* [AWS RDS Documentation](https://docs.aws.amazon.com/rds/) - Official AWS RDS docs
* [Rootly CloudWatch Integration](https://docs.rootly.com/docs/cloudwatch) - Rootly official docs
* [GitHub PR #582](https://github.com/g2crowd/infrastructure/pull/582) - Rootly Terraform Module

---

## Quick Reference Commands

### Check SNS Subscription Status

```shell
# List all subscriptions for CloudWatch SNS topic
aws sns list-subscriptions-by-topic \
  --topic-arn arn:aws:sns:us-east-1:554109440652:PagerDutyCloudWatchIntegration \
  --region us-east-1
```

### Manually Trigger Test Alarm

```shell
# Set alarm to ALARM state (for testing)
aws cloudwatch set-alarm-state \
  --alarm-name "production-ue-ue-two-db-instance-cpu-alarm" \
  --state-value ALARM \
  --state-reason "Manual test for Rootly validation" \
  --region us-east-1
```

### View Recent Alarm History

```shell
# Get alarm history for last 24 hours
aws cloudwatch describe-alarm-history \
  --alarm-name "production-ue-ue-db-cluster-cpu-alarm" \
  --max-records 50 \
  --region us-east-1
```

### Check Current Alarm States

```shell
# List all alarms and their current states
aws cloudwatch describe-alarms \
  --alarm-name-prefix "production-ue-" \
  --region us-east-1 \
  --query 'MetricAlarms[*].[AlarmName,StateValue]' \
  --output table
```

### Verify RDS Metrics

```shell
# Get current CPU utilization for database
aws cloudwatch get-metric-statistics \
  --namespace AWS/RDS \
  --metric-name CPUUtilization \
  --dimensions Name=DBInstanceIdentifier,Value=production-ue-ue-one \
  --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 300 \
  --statistics Average \
  --region us-east-1
```

---

## Future Improvements

### Q1 2026

1. **Add Missing Metrics:**

    * Connection count monitoring (approaching max_connections)
    * Database deadlock detection alerts
    * Autovacuum effectiveness metrics and alerts
    
2. **Fix Critical Issue:**

    * Enable actions on "UE RDS Max Transaction Id" alarm
    * Jira ticket: TBD
    
3. **Standardize Naming:**

    * Migrate all alarms to consistent naming convention
    * Document naming standards
    * Clean up potential duplicate alarms
    
4. **Terraform IaC Completion:**

    * Add Rootly SNS subscriptions to Terraform (currently manual)
    * Ensure all configurations version-controlled
    * Remove PagerDuty subscription resources
    

### Q2 2026

5. **Predictive Alerts:**

    * Implement anomaly detection using CloudWatch anomaly detection
    * Trend-based alerting ("storage will fill in X days")
    * Machine learning-based dynamic thresholds
    
6. **Enhanced RDS Monitoring:**

    * Integrate Performance Insights metrics
    * Add Enhanced Monitoring metrics (OS-level)
    * Query performance insights alerts
    * Custom metric alarms for application-specific patterns
    
7. **Dashboard Creation:**

    * Unified RDS health dashboard in CloudWatch
    * Link from Rootly incidents to dashboard
    * Historical trending and capacity planning
    

---

## Migration Timeline and Status

### Completed ✅

**November 19, 2025:**

1. ✅ Obtained Rootly CloudWatch webhook URL from Alert Sources
2. ✅ Created new HTTPS subscription in SNS topic `PagerDutyCloudWatchIntegration`
3. ✅ Subscription auto-confirmed by Rootly (< 2 minutes)
4. ✅ Validation testing performed successfully
5. ✅ Dual-send operation confirmed working

**Validation Test:**

* Alarm: `production-ue-ue-two-db-instance-cpu-alarm`
* Method: Temporarily lowered threshold from 90% to 22%
* Duration: 5 minutes
* Results: Both PagerDuty and Rootly received alerts correctly, auto-resolved when cleared

**November 20-30, 2025:**

* ✅ 24-48 hour validation period completed
* ✅ All alarms confirmed routing to both platforms
* ✅ No missed alerts or discrepancies
* ✅ Auto-resolution working correctly in both platforms

**December 1, 2025:**

* ✅ Comprehensive documentation created in Confluence
* ✅ Terraform patterns documented from PR #582

### In Progress 🔄

* 🔄 Creating Terraform configurations for SNS subscription IaC
* 🔄 Planning PagerDuty subscription removal

### Remaining ⏳

**After Documentation Review:**

1. ⏳ Remove PagerDuty SNS subscription (manual or Terraform)
2. ⏳ Update Terraform to manage Rootly subscription as IaC
3. ⏳ Archive PagerDuty CloudWatch service (after 30-day grace period)
4. ⏳ Fix "No actions" alarm (UE RDS Max Transaction Id)
5. ⏳ Standardize alarm naming convention

---

## Migration Lessons Learned

### What Worked Well ✅

1. **Dual SNS Subscription Approach**

    * Zero monitoring gaps during transition
    * Real-world validation without risk
    * Easy rollback if issues discovered
    * Parallel operation built confidence
    
2. **Terraform-Managed Alarms**

    * Easy to identify all alarms (search for `aws_cloudwatch_metric_alarm`)
    * No manual clicking through AWS Console
    * Configuration documented in version-controlled code
    * Can review changes via git history
    
3. **Test Alarm Validation**

    * Temporarily lowering threshold proved very effective
    * Quick validation (5-10 minutes vs hours)
    * Confirmed both platforms working before full migration
    * Low-risk testing approach
    
4. **Auto-Confirmation**

    * Rootly auto-confirmed SNS subscription within 2 minutes
    * No manual webhook verification needed
    * Faster setup than expected
    * Reduced manual steps and potential errors
    
5. **No Alarm Definition Changes Needed**

    * Alarms reference SNS topic ARN (not subscription endpoint)
    * Adding subscription doesn't require touching alarm configs
    * Reduced scope and risk significantly
    

### Challenges Encountered ⚠️

1. **Webhook URL Format Understanding**

    * Needed to understand Rootly's specific webhook URL format
    * Different from PagerDuty Events API structure
    * Required reading Rootly documentation
    
2. **Terraform Module Complexity**

    * Rootly provider requires multiple resource types (policy + path + level)
    * More complex than PagerDuty's single escalation_policy resource
    * Steeper learning curve
    
3. **Cross-Account Routing Unclear**

    * Initially unclear if g2buyerintent and g2analytics route through g2ue SNS topic
    * Required investigation of SNS cross-account permissions
    * Documentation gap identified
    
4. **Manual vs Terraform Workflow**

    * Created subscriptions manually first for speed
    * Need follow-up work to add to Terraform for IaC compliance
    * Two-step process (manual then Terraform) creates temporary drift
    

### Best Practices Established 📚

1. **Always test with temporary threshold changes** before assuming integration works
2. **Maintain parallel operation minimum 48 hours** for production-critical systems
3. **Document webhook URLs and subscription ARNs** immediately for troubleshooting
4. **Use infrastructure-as-code for SNS subscriptions** (not just manual console clicking)
5. **Validate auto-resolution** is as important as alert delivery testing
6. **Track all alarms during validation** in spreadsheet or document
7. **Test in one account first** before rolling out to all accounts

---

## Key Contacts

| Role | Name | Slack | Email | Responsibility |
| --- | --- | --- | --- | --- |
| **SRE Lead** | Aaron Henderson | @ahenderson | [ahenderson@g2.com](mailto:ahenderson@g2.com) | Primary on-call, Rootly config, CloudWatch monitoring |
| **SRE APAC** | Deepan | @deepan | [deepan@g2.com](mailto:deepan@g2.com) | APAC on-call coverage |
| **SRE APAC** | Vatsal | @vatsal | [vatsal@g2.com](mailto:vatsal@g2.com) | APAC on-call coverage |
| **Platform Manager** | Tomas Caraccia | @tcaraccia | [tcaraccia@g2.com](mailto:tcaraccia@g2.com) | Migration oversight, escalation |
| **Platform Director** | Thomas Caraccia | @thomas | [thomas@g2.com](mailto:thomas@g2.com) | Executive escalation |
| **Database Expert** | Dhruv Luthra | @dhruv | [dhruv@g2.com](mailto:dhruv@g2.com) | PostgreSQL-specific issues (GDE team) |

**Slack Channels:**

* **#platform** - Primary engineering discussion, CloudWatch alerts
* **#devs** - Emergency escalation channel
* **#911** - Production incident coordination

---

## Migration Timeline Summary

| Date | Milestone | Status | Notes |
| --- | --- | --- | --- |
| Nov 19, 2025 | Rootly webhook created | ✅ Complete | Alert source configured |
| Nov 19, 2025 | SNS subscription added | ✅ Complete | Manual via AWS Console |
| Nov 19, 2025 | Test alarm validation | ✅ Complete | CPU alarm test successful |
| Nov 19-30, 2025 | Dual-send validation | ✅ Complete | 11 days of parallel operation |
| Dec 1, 2025 | Documentation complete | ✅ Complete | This page and PR #582 docs |
| TBD | Remove PagerDuty subscription | ⏳ Pending | After team review |
| TBD | Terraform IaC for Rootly | ⏳ Pending | Add subscription to code |
| TBD | Fix "No actions" alarm | ⏳ Pending | Transaction ID monitoring |
| Q1 2026 | Archive PagerDuty service | ⏳ Planned | 30 days after removal |

---

**Contact:** Aaron Henderson (@ahenderson) or #platform Slack channel      
**Review Frequency:** Quarterly or after major infrastructure changes      
**Next Review:** March 2026      
**Related Epic:** [PE-427 - PagerDuty to Rootly Migration](https://g2crowd.atlassian.net/browse/PE-427)