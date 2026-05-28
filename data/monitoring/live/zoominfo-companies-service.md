## Executive Summary

ZoomInfo provides G2 with quarterly CSV data drops containing company/organization data. This data is stored in an S3 bucket (`g2-zoom-info`) and ingested into a PostgreSQL database managed by the **Companies Service**. The "current" active version is controlled by an environment variable (`ZOOM_INFO_DATA_VERSION_TAG`) which needs to be manually updated via the SSM Parameter Store after a new data version is ready.

---

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────────────────────────┐
│                         ZOOMINFO DATA FLOW ARCHITECTURE                         │
├─────────────────────────────────────────────────────────────────────────────────┤
│                                                                                 │
│  ┌──────────────┐     Quarterly CSV Drop     ┌────────────────────────────────┐ │
│  │   ZoomInfo   │ ───────────────────────────>│  S3: g2-zoom-info bucket      │ │
│  │  (External)  │    ~1000 org files +       │  (AWS: G2 Core Services)      │ │
│  └──────────────┘    1 description file      │  Account: 582742238637        │ │
│                                              └────────────────────────────────┘ │
│                                                        │                        │
│                   ┌────────────────────────────────────┤                        │
│                   │                                    │                        │
│                   ▼                                    ▼                        │
│  ┌─────────────────────────────┐     ┌─────────────────────────────────────┐   │
│  │  GDE Pipeline (Snowflake)   │     │  Manual Process (Current)           │   │
│  │  - Ingests data to Snowflake│     │  - SSH into Companies Service box   │   │
│  │  - Feeds ZI PostgreSQL      │     │  - Rails console                    │   │
│  │  - Updates DATA tables      │     │  - Create DataVersion record        │   │
│  │  - Does NOT update metadata │     │  - Set SSM parameter                │   │
│  └─────────────────────────────┘     └─────────────────────────────────────┘   │
│                   │                                    │                        │
│                   ▼                                    ▼                        │
│  ┌─────────────────────────────────────────────────────────────────────────┐   │
│  │                    COMPANIES SERVICE (Separate Repo)                    │   │
│  │  PostgreSQL: production-companiesservice.cluster-*.rds.amazonaws.com    │   │
│  │  SSM Parameter: ZOOM_INFO_DATA_VERSION_TAG = "20240401" (current)      │   │
│  └─────────────────────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────────────────────┘
```

---

## Key Components

### 1. S3 Bucket Structure

* **Bucket**: `g2-zoom-info`
* **AWS Account**: G2 Core Services (582742238637)
* **Console Link**: https://582742238637-5gkynz67.us-east-1.console.aws.amazon.com/s3/buckets/g2-zoom-info

**Typical folder structure:**

```
g2-zoom-info/
├── ZI_COMP_STANDARD_Global_20250701/      # ~1000 organization CSV.gz files
├── ZI_COMP_DESCRIPTION_20250701/          # Single large description file
└── ingestion/                             # Processed/staged files
```

### 2. zoom_info Gem (Ruby Engine)

* **Location**: Separate GitHub repo, installed as gem `zoom_info` (~> 0.2)
* **Purpose**: Provides models, services, and jobs for data version management

| Class | Purpose |
| --- | --- |
| `ZoomInfo::DataVersion` | Model for version metadata (tag, state, table names, S3 paths) |
| `ZoomInfo::DataFile` | Model for individual file records (deprecated) |
| `ZoomInfo::CreateDataVersion` | Service to create new version record |
| `ZoomInfo::Config` | Singleton config with `data_version_tag` and `data_version` accessors |

### 3. Data Version State Machine

```
pending (initial) → ingesting → enriching → ready
                                          ↑ fail! (from any state)
```

---

## Current Process (What Should Happen)

### Step 1: Data Preparation (Manual)

1. ZoomInfo drops data to S3 bucket
2. Engineer downloads the description file
3. Splits it using GNU Parallel (it exceeds RDS `aws_s3` extension limits):

    ```shell
    cat ZI_COMP_DESCRIPTION_20250701.csv | parallel --header : --pipe -N1000000 'cat >part-{#}-ZI_COMP_DESCRIPTION_20250701.csv'
    ```
4. Gzip and upload split parts back to S3

### Step 2: Create Data Version Record (Manual via Rails Console)

```ruby
# SSH into Companies Service box via OpenLens, then rails c
version = ZoomInfo::DataVersion.create!(
  state: 'ready',
  tag: '20250701',
  organizations_table_name: 'zi_comp_standard_global_20250701',
  organization_descriptions_table_name: 'zi_comp_description_20250701',
  s3_region_name: 'us-east-1',
  s3_bucket_name: 'g2-zoom-info',
  organizations_s3_folder_object_key: 'ZI_COMP_STANDARD_Global_20250701',
  organization_descriptions_s3_folder_object_key: 'ZI_COMP_DESCRIPTION_20250701'
)
```

### Step 3: Set SSM Parameter (Manual)

Update the SSM parameter `ZOOM_INFO_DATA_VERSION_TAG` to match the new tag (e.g., `20250701`).

### Step 4: Deployment/Restart

The Companies Service needs to pick up the new environment variable value.

---

## Why the Version Wasn't Updated (Root Cause Analysis)

| Issue | Description | Impact |
| --- | --- | --- |
| **GDE Updates Data, Not Metadata** | The GDE pipeline ingests data into Snowflake and feeds the ZI PostgreSQL tables, but it does NOT create/update the `zoom_info_data_versions` metadata table | Data exists but is not "registered" as a version |
| **No Notification System** | There is no automated notification when a new data drop arrives or when GDE completes ingestion | Engineers don't know when to create the version record |
| **Manual Process Required** | Creating the `DataVersion` record and updating the SSM parameter are both manual steps requiring SSH access to production | Easy to miss or delay |
| **Deprecated Jobs Not Running** | `IngestDataVersionJob` and `IngestDataFileJob` are deprecated and no longer run | The automated ingestion pipeline is inactive |

---

## Recommendations for Improvement

### Short-Term (Quick Wins)

1. **Add Slack Notification from GDE** - When GDE completes ingestion, send a Slack message with data version tag, table names, timestamp
2. **Create a Simple Script/Rake Task** - Automate DataVersion creation steps
3. **Document the Process** - Create a runbook with step-by-step instructions

### Medium-Term (Automation)

1. **S3 Event Notification → Lambda → Create DataVersion**
2. **Automated SSM Parameter Update**
3. **Health Check / Monitoring** - Add a check that compares current tag against available `ready` versions

### Long-Term (Full Automation)

```
S3 Drop → EventBridge → Step Functions →
  1. Validate files
  2. Split description file (if needed)
  3. Trigger GDE ingestion
  4. Wait for completion
  5. Create DataVersion record
  6. Run validation queries
  7. Update SSM parameter
  8. Notify stakeholders
```

---

## Quick Reference: Commands for Updates

### 1. Create DataVersion (via OpenLens → Companies Service Rails Console)

```ruby
ZoomInfo::DataVersion.create!(
  state: 'ready',
  tag: '20250701',
  organizations_table_name: 'zi_comp_standard_global_20250701',
  organization_descriptions_table_name: 'zi_comp_description_20250701',
  s3_region_name: 'us-east-1',
  s3_bucket_name: 'g2-zoom-info',
  organizations_s3_folder_object_key: 'ZI_COMP_STANDARD_Global_20250701',
  organization_descriptions_s3_folder_object_key: 'ZI_COMP_DESCRIPTION_20250701'
)
```

### 2. Verify Current State (PostgreSQL)

```sql
SELECT id, tag, state, organizations_table_name, created_at, updated_at
FROM zoom_info_data_versions
ORDER BY created_at DESC;
```

### 3. Update SSM Parameter (AWS CLI)

```shell
aws ssm put-parameter \
  --name /companies-service/production/ZOOM_INFO_DATA_VERSION_TAG \
  --value "20250701" \
  --overwrite
```

---

## Historical Data Versions

| ID | Tag | State | Organizations Table | Created |
| --- | --- | --- | --- | --- |
| a5c646c2-... | 20240401 | ready | zi_comp_standard_global_20240401 | 2024-04-25 |
| fa169ec5-... | 20240101 | ready | zi_comp_standard_global_20240101 | 2024-02-05 |
| d4070195-... | 20231001 | ready | zi_comp_standard_global_20231001 | 2023-11-18 |
| b4604d08-... | 2023Q3 | ready | zi_comp_standard_global_20230701 | 2023-08-18 |

---

## Key Resources

| Resource | Location |
| --- | --- |
| S3 Bucket Console | https://582742238637-5gkynz67.us-east-1.console.aws.amazon.com/s3/buckets/g2-zoom-info |
| Companies Service Repo | `g2crowd/companies_service` |
| ZoomInfo Gem Source | `g2crowd/zoom_info` |
| Production DB | `production-companiesservice.cluster-chv4xliataqo.us-east-1.rds.amazonaws.com` |

---

## Troubleshooting

### 1. `PG::CharacterNotInRepertoire: ERROR: invalid byte sequence for encoding "UTF8": 0x00`

**Fix for null characters:**

```shell
aws s3 cp s3://g2-zoom-info/path/filename.csv.gz .
gunzip filename.csv.gz
tr < filename.csv -d '\000' > filename_fixed.csv
mv filename_fixed.csv filename.csv
gzip filename.csv
aws s3 cp filename.csv.gz s3://g2-zoom-info/path/filename.csv.gz
```

### 2. Description file too large

```shell
aws s3 cp s3://g2-zoom-info/ZI_COMP_DESCRIPTION_20250701.csv.gz .
gunzip ZI_COMP_DESCRIPTION_20250701.csv.gz
cat ZI_COMP_DESCRIPTION_20250701.csv | parallel --header : --pipe -N1000000 'cat >part-{#}-ZI_COMP_DESCRIPTION_20250701.csv'
for file in part-*.csv; do gzip $file; done
for file in part-*.csv.gz; do aws s3 cp $file s3://g2-zoom-info/ZI_COMP_DESCRIPTION_20250701/$file; done
```
