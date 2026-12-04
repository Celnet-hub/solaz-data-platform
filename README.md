# Solaz Sustainable Apparel S.L. — Data Platform

**Consulting Partner:** Federated Engineers  
**Client:** Solaz Sustainable Apparel S.L. (Barcelona, Spain)  
**Stack:** Terraform (`>= 1.10`) · Snowflake · AWS (S3, IAM, SSM Parameter Store) · Apache Airflow · dbt Core & dbt Cloud

---

## 1. Project Overview

Solaz Sustainable Apparel S.L. is an eco-conscious fashion and footwear brand crafting apparel from upcycled marine plastics and organic textiles across three channels:
- **Direct-to-Consumer (D2C)** global e-commerce
- **Flagship Retail Boutiques** across Europe
- **B2B Wholesale** fashion partners

Historically, Solaz's analytical data was fragmented across three disconnected source systems, preventing leadership from calculating **True Omnichannel Net Margin per SKU** or reconciling real-time inventory variance:
1. **Amazon S3 Data Lake (`solaz-supplychain-lake-project`):** High-volume, semi-structured JSON telemetry (GZIP-compressed) from automated logistics centers and in-store RFID smart-tags.
2. **Operational PostgreSQL Database:** Transactional e-commerce core (customer accounts, product SKU catalog, and digital orders), extracted by Apache Airflow and landed in S3 as Parquet dumps.
3. **Google Spreadsheet (Wholesale & Boutique Operations):** Daily manual ledger tracking offline B2B wholesale orders, in-store POS price overrides, influencer seeding giveaways, and physical stock shrinkage/damage write-offs.

This repository codifies **100% of Solaz's cloud data infrastructure** in Terraform (zero manual "ClickOps") using an isolated **Medallion Architecture** (`SOLAZ_DEV` and `SOLAZ_PROD`) and establishes the foundation for dbt dimensional modeling in `dbt_solaz/`.

---

## 2. Architecture Overview

```mermaid
flowchart TD
  subgraph Sources["1. Source Systems"]
    PG["Operational PostgreSQL (D2C E-Commerce)"]
    GS["Google Sheets (Wholesale & POS Ledger)"]
    RFID["Logistics & Store RFID Telemetry (JSON.GZ)"]
  end

  subgraph AWS["2. AWS (eu-central-1)"]
    S3["S3 Bucket: solaz-supplychain-lake-project"]
    IAM["IAM Role: solaz-env-snowflake-s3-role"]
    SSM["SSM SecureString: /solaz/env/snowflake/dbt & airflow"]
  end

  subgraph Auth["3. Orchestration & Key Management"]
    TLS["Terraform tls_private_key (RSA 2048)"]
    AF["Apache Airflow (SOLAZ_ENV_AIRFLOW_USER)"]
    DBT["dbt Core & dbt Cloud (SOLAZ_ENV_DBT_USER)"]
  end

  subgraph Bronze["4. Snowflake Bronze / Staging (SOLAZ_DEV & SOLAZ_PROD)"]
    INT["Storage Integration: SOLAZ_ENV_S3_INTEGRATION"]
    STG_PG["STG_POSTGRES: CUSTOMERS, PRODUCTS, ORDERS"]
    STG_GS["STG_GOOGLE_SHEETS: WHOLESALE_POS_LEDGER"]
    STG_RFID["STG_S3_RFID: INVENTORY_RFID_SCANS_EXT"]
  end

  subgraph Analytics["5. Snowflake Silver & Gold (Compute: SOLAZ_ENV_WH)"]
    SILVER["INT_SILVER (Cleaned & Conformed Models)"]
    GOLD["MART_GOLD (5 Core Business Entities)"]
  end

  PG -->|"Airflow extract (Parquet)"| S3
  RFID -->|"events/dt=YYYY-MM-DD/"| S3
  GS -->|"Airflow sync"| AF

  S3 -->|"Prefix-scoped read"| IAM
  INT -->|"sts:AssumeRole + ExternalId"| IAM
  INT -->|"COPY INTO (S3_POSTGRES_STAGE)"| STG_PG
  INT -->|"External Table (S3_RFID_COLD_STAGE)"| STG_RFID
  AF -->|"COPY INTO / INSERT"| STG_PG
  AF -->|"INSERT / MERGE"| STG_GS

  TLS -->|"RSA_PUBLIC_KEY"| AF
  TLS -->|"RSA_PUBLIC_KEY"| DBT
  TLS -->|"PKCS8 Private Key"| SSM
  SSM -.->|"Fetch private key"| AF
  SSM -.->|"Fetch private key"| DBT

  STG_PG -->|"Read-only SELECT"| DBT
  STG_GS -->|"Read-only SELECT"| DBT
  STG_RFID -->|"Read-only SELECT"| DBT
  DBT -->|"Transform & test"| SILVER
  SILVER -->|"Dimensional marts"| GOLD
```

---

## 3. Repository Structure

```text
SOLAZ_Data_Platform/
├── README.md
├── .gitignore
├── dbt_solaz/                              # Reserved for dbt-core / dbt Cloud project
└── infra_as_code/
    ├── environments/
    │   ├── dev/
    │   │   ├── .terraform.lock.hcl         # Locked provider versions & checksums
    │   │   ├── backend.tf                  # S3 remote state (dev/solaz_data_platform/terraform.tfstate)
    │   │   ├── main.tf                     # Calls modules/snowflake for SOLAZ_DEV
    │   │   ├── outputs.tf                  # Exposes DEV resource names, IAM ARN, SSM paths
    │   │   ├── providers.tf                # AWS + Snowflake (SYSADMIN & SECURITYADMIN) + TLS + Time
    │   │   ├── terraform.tfvars.example    # Safe template (copy to local gitignored terraform.tfvars)
    │   │   └── variables.tf                # DEV input variables
    │   └── prod/
    │       ├── .terraform.lock.hcl         # Locked provider versions & checksums
    │       ├── backend.tf                  # S3 remote state (production/solaz_data_platform/terraform.tfstate)
    │       ├── main.tf                     # Calls modules/snowflake for SOLAZ_PROD
    │       ├── outputs.tf                  # Exposes PROD resource names, IAM ARN, SSM paths
    │       ├── providers.tf                # AWS + Snowflake (SYSADMIN & SECURITYADMIN) + TLS + Time
    │       ├── terraform.tfvars.example    # Safe template (copy to local gitignored terraform.tfvars)
    │       └── variables.tf                # PROD input variables
    └── modules/
        └── snowflake/
            ├── bronze_tables.tf                # Parquet format, S3 stage, 4 native Bronze tables
            ├── locals.tf                       # Derived prefixes, schema sets, PEM key stripping
            ├── main.tf                         # Database, managed-access Medallion schemas, warehouse
            ├── outputs.tf                      # Module outputs (sensitive external_id marked)
            ├── providers.tf                    # Required providers & configuration_aliases
            ├── rbac.tf                         # Least-privilege roles, service users, and grants
            ├── s3_telemetry_external_tables.tf # JSON GZIP format, RFID stage, partitioned external table
            ├── storage_integration.tf          # Environment-scoped S3 integration, IAM role/policy, 20s wait
            ├── tls.tf                          # RSA 2048 key generation & AWS SSM SecureString storage
            └── variables.tf                    # Module interface & validation rules
```

> **Local-only files (gitignored):** `terraform.tfvars`, `.terraform/`, `*.tfstate*`, `*.p8`, `*.pub`, and `*.pem` are excluded via [`.gitignore`](.gitignore). Never commit private keys or variable files containing environment secrets.

---

## 4. Infrastructure as Code (`infra_as_code/`)

### Region & Remote State Isolation
- **Standardized AWS Region:** `eu-central-1` across S3 state backends, IAM resources, SSM parameters, and the S3 data lake bucket.
- **Remote Backend (`solaz-tfstate-bucket`):**
  - `dev`: `key = "dev/solaz_data_platform/terraform.tfstate"`
  - `prod`: `key = "production/solaz_data_platform/terraform.tfstate"`
- **State Security & Locking:** Configured with `encrypt = true` and `use_lockfile = true` (Terraform native S3 lockfiles, requiring no separate DynamoDB table).

### Toolchain & Provider Constraints
- **Terraform CLI:** `>= 1.10, < 2.0`
- **Providers:**
  - `hashicorp/aws` `~> 6.0` (root provider applies `default_tags`: `Project = "Solaz-Data-Platform"`, `Environment = "DEV" | "PROD"`, `ManagedBy = "Terraform"`)
  - `snowflakedb/snowflake` `~> 2.24` (with `preview_features_enabled = ["snowflake_table_resource", "snowflake_external_table_resource"]`)
  - `hashicorp/tls` `~> 4.0`
  - `hashicorp/time` `~> 0.12`
- **Lockfiles:** `.terraform.lock.hcl` is committed in both `environments/dev/` and `environments/prod/` so local developers and CI runners resolve identical provider versions and hashes.

### Environment Isolation in Snowflake

| Setting | `DEV` (`environments/dev`) | `PROD` (`environments/prod`) |
|---|---|---|
| **Database** | `SOLAZ_DEV` | `SOLAZ_PROD` |
| **Compute Warehouse** | `SOLAZ_DEV_WH` (`auto_suspend = 60`, `initially_suspended = true`) | `SOLAZ_PROD_WH` (`auto_suspend = 60`, `initially_suspended = true`) |
| **Statement Timeout** | `1800` seconds (30 min) | `1800` seconds (30 min) |
| **Medallion Schemas** | `STG_POSTGRES`, `STG_S3_RFID`, `STG_GOOGLE_SHEETS`, `INT_SILVER`, `MART_GOLD` (all `with_managed_access = true`) | Same 5 schemas (all `with_managed_access = true`) |
| **`allow_dbt_create_schema`** | `true` (enables dbt Slim-CI ephemeral PR schemas) | `false` (strictly locked to provisioned schemas) |
| **Storage Integration** | `SOLAZ_DEV_S3_INTEGRATION` | `SOLAZ_PROD_S3_INTEGRATION` |
| **AWS IAM Role** | `solaz-dev-snowflake-s3-role` | `solaz-prod-snowflake-s3-role` |
| **SSM Key Prefix** | `/solaz/dev/snowflake/{dbt,airflow}/private_key` | `/solaz/prod/snowflake/{dbt,airflow}/private_key` |

### Unified S3 Storage Integration & IAM Propagation Guard
Both environments read from the existing bucket `solaz-supplychain-lake-project`, while remaining isolated in Snowflake via environment-prefixed account-level integrations (`SOLAZ_DEV_S3_INTEGRATION` and `SOLAZ_PROD_S3_INTEGRATION`):
- **Prefix-scoped IAM Policy (`solaz-{dev,prod}-snowflake-s3-read`):** Grants `s3:GetObject` / `s3:GetObjectVersion` and conditional `s3:ListBucket` **only** under `postgres-dumps/*`, `google-sheets-dumps/*`, and `events/*`, plus `s3:GetBucketLocation` on the bucket.
- **Circular Dependency Resolution:** `snowflake_storage_integration_aws` accepts a constructed role ARN string (`local.aws_iam_role_arn`), and `aws_iam_role` trusts `describe_output[0].iam_user_arn` and `describe_output[0].external_id`.
- **IAM Propagation Delay:** `time_sleep.wait_for_iam_propagation` waits `20s` after attaching the IAM policy before Terraform creates Snowflake external stages or external tables, preventing transient `sts:AssumeRole` errors on fresh applies.

### Bronze Layer (Hybrid Declarative Ingestion)
Defined in [`bronze_tables.tf`](infra_as_code/modules/snowflake/bronze_tables.tf) and [`s3_telemetry_external_tables.tf`](infra_as_code/modules/snowflake/s3_telemetry_external_tables.tf) using non-deprecated Snowflake v2 resources:
- **PostgreSQL Dumps (`STG_POSTGRES`):**
  - `snowflake_file_format_parquet.postgres_parquet` (`SNAPPY` compression)
  - `snowflake_stage_external_s3.s3_postgres_dumps` (`S3_POSTGRES_STAGE` -> `s3://solaz-supplychain-lake-project/postgres-dumps/`)
  - Native tables (`CUSTOMERS`, `PRODUCTS`, `ORDERS`) with `_LOADED_AT` (`CURRENT_TIMESTAMP()`) and `_SOURCE_FILE_NAME` audit columns for Airflow `COPY INTO` loads.
- **Google Sheets Ledger (`STG_GOOGLE_SHEETS`):**
  - `WHOLESALE_POS_LEDGER` stores business fields as `VARCHAR` so malformed manual spreadsheet entries never break ingestion and can be safely cast/cleaned in dbt, alongside `_SYNCED_AT`, `_ROW_NUMBER`, and `_SHEET_TAB` metadata columns.
- **Cold RFID Telemetry (`STG_S3_RFID`):**
  - `snowflake_file_format_json.rfid_json_gzip` (`GZIP`, `strip_outer_array = "true"`)
  - `snowflake_stage_external_s3.s3_rfid_cold` (`S3_RFID_COLD_STAGE` -> `s3://solaz-supplychain-lake-project/events/`)
  - Partitioned `snowflake_external_table.inventory_rfid_scans_ext` (`INVENTORY_RFID_SCANS_EXT`) partitioned by `PARTITION_DATE`:
    ```sql
    TO_DATE(SPLIT_PART(SPLIT_PART(METADATA$FILENAME, '=', 2), '/', 1), 'YYYY-MM-DD')
    ```

### Least-Privilege Medallion RBAC & Service User Keys
Managed in [`rbac.tf`](infra_as_code/modules/snowflake/rbac.tf) and [`tls.tf`](infra_as_code/modules/snowflake/tls.tf) using two Snowflake provider aliases:
- **Default (`SYSADMIN`):** Databases, schemas, warehouses, storage integrations, file formats, external stages, and tables.
- **`snowflake.securityadmin` (`SECURITYADMIN`):** Account roles, `snowflake_service_user` resources (`TYPE = SERVICE`, key-pair auth only), and all privilege grants (required because schemas use `with_managed_access = true`).

| Role / Service User | Warehouse & DB | `STG_*` (Bronze) | `INT_SILVER` & `MART_GOLD` | Stages, Formats & Integration |
|---|---|---|---|---|
| `SOLAZ_{ENV}_AIRFLOW_ROLE`<br>(`SOLAZ_{ENV}_AIRFLOW_USER`) | `USAGE` on `SOLAZ_{ENV}_WH` & `SOLAZ_{ENV}` | `USAGE` on schemas; `SELECT`, `INSERT`, `UPDATE`, `DELETE`, `TRUNCATE` on all & future tables; `SELECT` on external table | *No access* | `USAGE` on `SOLAZ_{ENV}_S3_INTEGRATION` and file formats; `USAGE, READ` on external stages |
| `SOLAZ_{ENV}_DBT_ROLE`<br>(`SOLAZ_{ENV}_DBT_USER`) | `USAGE, OPERATE` on `SOLAZ_{ENV}_WH`; `USAGE` on `SOLAZ_{ENV}` (+ `CREATE SCHEMA` in `DEV` only) | Read-only: `USAGE` on schemas; `SELECT` on all & future tables + external table | `USAGE, CREATE TABLE, CREATE VIEW, CREATE STAGE, CREATE FILE FORMAT`; DML on future tables & `SELECT` on future views | *No stage/integration access* |

- **Key Management (`tls.tf`):** `tls_private_key` generates 2048-bit RSA key pairs for `dbt` and `airflow`. Public keys (stripped of PEM headers via regex in [`locals.tf`](infra_as_code/modules/snowflake/locals.tf)) are bound directly to each `snowflake_service_user`, and the PKCS#8 private keys are written as encrypted `SecureString` parameters in AWS SSM Parameter Store.

---

## 5. Prerequisites & One-Time Bootstrap

### Local Tools
- [Terraform](https://developer.hashicorp.com/terraform/install) `>= 1.10, < 2.0`
- [AWS CLI v2](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html) authenticated to the target AWS account in `eu-central-1` (permissions for S3 state bucket, IAM, and SSM Parameter Store)
- `openssl` for generating the Terraform service user RSA key pair

### Step 1: Generate a Terraform Service User Key Pair (Outside the Repo)
```bash
mkdir -p ~/.ssh/snowflake
chmod 700 ~/.ssh/snowflake

# Generate unencrypted 2048-bit PKCS#8 private key
openssl genrsa 2048 | openssl pkcs8 -topk8 -inform PEM -out ~/.ssh/snowflake/terraform_svc.p8 -nocrypt
chmod 600 ~/.ssh/snowflake/terraform_svc.p8

# Derive the public key and print the single-line body for Snowflake
openssl rsa -in ~/.ssh/snowflake/terraform_svc.p8 -pubout -out ~/.ssh/snowflake/terraform_svc.pub
grep -v '^-----' ~/.ssh/snowflake/terraform_svc.pub | tr -d '\n' && echo
```

### Step 2: One-Time Snowflake Account Bootstrap (`ACCOUNTADMIN`)
Run once in Snowflake to configure `TERRAFORM_SVC`, grant the required roles/account privilege, and provision a dedicated permanent warehouse (`TERRAFORM_WH`) so `snowflake_table` DDL works cleanly across both fresh applies and destroys:

```sql
USE ROLE ACCOUNTADMIN;

-- 1. Dedicated, auto-suspending warehouse for Terraform DDL outside dev/prod state
CREATE WAREHOUSE IF NOT EXISTS TERRAFORM_WH
  WAREHOUSE_SIZE = 'XSMALL'
  AUTO_SUSPEND = 60
  AUTO_RESUME = TRUE
  INITIALLY_SUSPENDED = TRUE;

GRANT OWNERSHIP ON WAREHOUSE TERRAFORM_WH TO ROLE SYSADMIN REVOKE CURRENT GRANTS;

-- 2. Terraform service user (key-pair auth only)
CREATE USER IF NOT EXISTS TERRAFORM_SVC
  TYPE = SERVICE
  DEFAULT_ROLE = SYSADMIN
  DEFAULT_WAREHOUSE = TERRAFORM_WH
  RSA_PUBLIC_KEY = '<paste-single-line-public-key-from-step-1>';

-- 3. Required role & integration permissions
GRANT ROLE SYSADMIN TO USER TERRAFORM_SVC;
GRANT ROLE SECURITYADMIN TO USER TERRAFORM_SVC;
GRANT CREATE INTEGRATION ON ACCOUNT TO ROLE SYSADMIN;
```

---

## 6. Deployment & Operations Runbook

### 1. Configure Local Variables (`dev` or `prod`)
```bash
cd infra_as_code/environments/dev   # or environments/prod
cp terraform.tfvars.example terraform.tfvars
```

Populate `terraform.tfvars` (gitignored) with your account details:
```hcl
aws_region                 = "eu-central-1"
snowflake_org_name         = "<your-snowflake-org-name>"
snowflake_account_name     = "<your-snowflake-account-name>"
snowflake_user             = "TERRAFORM_SVC"
snowflake_warehouse        = "TERRAFORM_WH"
snowflake_private_key_path = "/home/<user>/.ssh/snowflake/terraform_svc.p8"
s3_bucket_name             = "solaz-supplychain-lake-project"
```

### 2. Initialize, Plan, and Apply
```bash
cd infra_as_code/environments/dev   # or environments/prod
terraform init
terraform plan
terraform apply
```

### 3. Retrieve Service User Private Keys from AWS SSM
Airflow and dbt runners can fetch their PKCS#8 private keys at runtime without storing keys in Git:
```bash
# dbt DEV private key
aws ssm get-parameter \
  --region eu-central-1 \
  --name /solaz/dev/snowflake/dbt/private_key \
  --with-decryption \
  --query Parameter.Value \
  --output text

# Airflow PROD private key
aws ssm get-parameter \
  --region eu-central-1 \
  --name /solaz/prod/snowflake/airflow/private_key \
  --with-decryption \
  --query Parameter.Value \
  --output text
```

### 4. Tear Down an Environment
```bash
cd infra_as_code/environments/dev
terraform destroy
```

---

## 7. Module Inputs & Outputs (`modules/snowflake`)

### Inputs ([`variables.tf`](infra_as_code/modules/snowflake/variables.tf))

| Name | Type | Default | Description |
|---|---|---|---|
| `env` | `string` | *(required)* | Environment prefix (`"DEV"` or `"PROD"`, validated) |
| `database_name` | `string` | *(required)* | Snowflake database name (`SOLAZ_DEV` or `SOLAZ_PROD`) |
| `medallion_schemas` | `list(string)` | `["STG_POSTGRES", "STG_S3_RFID", "STG_GOOGLE_SHEETS", "INT_SILVER", "MART_GOLD"]` | Medallion schemas per source system and layer |
| `warehouse_size` | `string` | `"X-SMALL"` | Virtual warehouse size for the environment |
| `data_retention_time_in_days` | `number` | `1` | Snowflake Time Travel retention period in days |
| `statement_timeout_in_seconds` | `number` | `1800` | Maximum query timeout in seconds on the compute warehouse |
| `allow_dbt_create_schema` | `bool` | `false` | Grants `CREATE SCHEMA` to `DBT_ROLE` (enabled in `DEV` for Slim-CI) |
| `s3_bucket_name` | `string` | `"solaz-supplychain-lake-project"` | Existing S3 bucket for Postgres dumps, Google Sheets dumps, and RFID telemetry |
| `postgres_s3_prefix` | `string` | `"postgres-dumps/"` | S3 prefix for Airflow PostgreSQL exports |
| `google_sheets_s3_prefix` | `string` | `"google-sheets-dumps/"` | S3 prefix for Google Sheets wholesale/POS exports |
| `rfid_s3_prefix` | `string` | `"events/"` | S3 prefix for partitioned RFID JSON.GZ logs |
| `ssm_parameter_prefix` | `string` | `"/solaz"` | Base AWS SSM Parameter Store path prefix |

### Outputs ([`outputs.tf`](infra_as_code/modules/snowflake/outputs.tf))

| Output | Sensitive | Description |
|---|---|---|
| `database_name` | No | Provisioned Snowflake database name |
| `warehouse_name` | No | Provisioned Snowflake compute warehouse name |
| `schemas` | No | Map of Medallion schema keys to fully qualified names |
| `storage_integration_name` | No | Snowflake AWS S3 storage integration name |
| `storage_integration_aws_iam_user_arn` | No | Snowflake-generated AWS IAM user ARN trusted by the IAM role |
| `storage_integration_aws_external_id` | Yes | Snowflake-generated AWS External ID used in the IAM trust policy |
| `aws_iam_role_arn` | No | ARN of the AWS IAM role assumed by Snowflake |
| `dbt_role_name` / `dbt_user_name` | No | Snowflake role and service user names for dbt |
| `dbt_private_key_ssm_parameter_name` | No | SSM Parameter Store path for the dbt PKCS#8 private key |
| `airflow_role_name` / `airflow_user_name` | No | Snowflake role and service user names for Airflow |
| `airflow_private_key_ssm_parameter_name` | No | SSM Parameter Store path for the Airflow PKCS#8 private key |

---

## 8. Data Modeling & dbt Standards (`dbt_solaz/`)

The `dbt_solaz/` directory is reserved for the dbt project delivering Solaz's **5 Core Business Entities** across the Silver (`INT_SILVER`) and Gold (`MART_GOLD`) layers:

| Entity | Layer | Source Systems | Key Attributes |
|---|---|---|---|
| `dim_customers` | Silver / Gold | PostgreSQL | `customer_id`, `registration_date`, `customer_tier`, `country_code`, `preferred_language`, `is_active` |
| `dim_products` | Silver / Gold | PostgreSQL | `sku_id`, `product_name`, `category`, `upcycled_material_type`, `manufacturing_cost_eur`, `retail_msrp_eur` |
| `fact_inventory_rfid_scans` | Silver / Gold | S3 RFID + PostgreSQL | `scan_id`, `sku_id`, `facility_id`, `scan_timestamp`, `scan_type`, `rfid_tag_status` |
| `fact_omnichannel_sales` | Silver / Gold | PostgreSQL + Google Sheets | `transaction_id`, `sku_id`, `customer_id`, `transaction_timestamp`, `sales_channel`, `units_sold`, `gross_revenue_eur`, `promotional_discount_eur`, `shrinkage_writeoff_eur`, `net_revenue_eur` |
| `fct_daily_sku_profitability` | Gold Mart | All 4 Silver entities | `date`, `sku_id`, `category`, `sales_channel`, `total_units_sold`, `total_net_revenue_eur`, `total_manufacturing_cost_eur`, `net_profit_margin_percentage`, `current_inventory_stock_count` |

### dbt Engineering Conventions
1. **Medallion Folder Hierarchy:** Three-layer hierarchy (`staging/`, `intermediate/`, `marts/`) with **one sub-folder per source system** in staging.
2. **File Naming:** Prefix models by layer (`stg_`, `int_`, `dim_`, `fct_`) and separate source system from entity with a **double underscore**: `stg_{source_system}__{entity}` (e.g., `stg_postgres__orders`).
3. **Materializations:** Follow dbt best practices (e.g., `view` for staging models, `table` / `incremental` for marts).
4. **Import CTEs:** Place all `{{ ref('...') }}` / `{{ source('...', '...') }}` calls in Import CTEs at the top of each model, named after the referenced table, pruning unused columns and filtering unneeded rows early.
5. **SQL Formatting:** All field names, SQL keywords, and function names must be **lowercase**.
6. **Git & Slim-CI Workflow:** Engineers develop locally with `dbt-core` targeting `SOLAZ_DEV`; Pull Requests trigger **dbt Cloud Slim-CI** in ephemeral `SOLAZ_DEV` schemas before merging to `main` for automated production orchestration in `SOLAZ_PROD`.

---

## 9. Troubleshooting & Operational Notes

| Symptom | Root Cause | Resolution |
|---|---|---|
| `000606 (57P03): No active warehouse selected in the current session` on `snowflake_table` | `snowflake_table` requires an active warehouse during plan/apply, and neither `provider "snowflake"` (`warehouse`) nor `TERRAFORM_SVC` (`DEFAULT_WAREHOUSE`) supplies one usable by `SYSADMIN`. | Run the [Step 2 bootstrap SQL](#step-2-one-time-snowflake-account-bootstrap-accountadmin) to set `DEFAULT_WAREHOUSE = TERRAFORM_WH` (owned by `SYSADMIN`), or pass `warehouse` on the `SYSADMIN` provider block. |
| `390201 (08004): The requested warehouse does not exist or not authorized` | Either `COMPUTE_WH` is owned by `ACCOUNTADMIN` (no `USAGE` granted to `SYSADMIN`), or `providers.tf` references an environment-managed warehouse (`SOLAZ_DEV_WH`) before creation or after it was dropped during a partial `destroy`. | Use a permanent warehouse outside the `dev`/`prod` stacks (`TERRAFORM_WH`), or pass `-var=snowflake_warehouse=` to finish dropping non-table objects. |
| `003167 (42601): Error assuming AWS_ROLE` on `snowflake_external_table` | AWS IAM role/trust-policy propagation delay immediately after role creation. | Handled automatically by `time_sleep.wait_for_iam_propagation` (`20s`) in [`storage_integration.tf`](infra_as_code/modules/snowflake/storage_integration.tf). |
| Perpetual warehouse size diff (`"X-SMALL"` vs `"XSMALL"`) | Snowflake accepts `"X-SMALL"` on creation and normalizes it to `"XSMALL"` in `SHOW WAREHOUSES` output. | Set `warehouse_size = "XSMALL"` (or `"SMALL"`, etc.) in `environments/{dev,prod}/main.tf` if a persistent plan diff appears. |
