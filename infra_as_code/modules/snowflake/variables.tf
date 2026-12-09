variable "env" {
  description = "Environment prefix (DEV or PROD)"
  type        = string

  validation {
    condition     = contains(["DEV", "PROD"], var.env)
    error_message = "env must be either \"DEV\" or \"PROD\"."
  }
}

variable "database_name" {
  description = "Snowflake database name (SOLAZ_DEV or SOLAZ_PROD)"
  type        = string
}

variable "medallion_schemas" {
  description = "Medallion architecture schemas per source system and layer"
  type        = list(string)
  default = [
    "STG_POSTGRES",
    "STG_S3_RFID",
    "STG_GOOGLE_SHEETS",
    "INT_SILVER",
    "MART_GOLD",
  ]
}

variable "warehouse_size" {
  description = "Virtual warehouse size for the environment"
  type        = string
  default     = "X-SMALL"
}

variable "data_retention_time_in_days" {
  description = "Snowflake Time Travel retention period in days (1 for DEV, 7+ for PROD)"
  type        = number
  default     = 1
}

variable "statement_timeout_in_seconds" {
  description = "Maximum query execution timeout in seconds on the compute warehouse"
  type        = number
  default     = 1800
}

variable "allow_dbt_create_schema" {
  description = "Allow DBT_ROLE to create ephemeral schemas (e.g., true in DEV for dbt Slim-CI, false in PROD)"
  type        = bool
  default     = false
}

variable "s3_bucket_name" {
  description = "Existing S3 data lake bucket hosting Postgres dumps, Google Sheets dumps, and RFID telemetry"
  type        = string
  default     = "solaz-supplychain-lake-project"
}

variable "postgres_s3_prefix" {
  description = "S3 prefix for Airflow PostgreSQL e-commerce dumps"
  type        = string
  default     = "postgres-dumps/"
}

variable "google_sheets_s3_prefix" {
  description = "S3 prefix for Google Sheets wholesale/POS dumps"
  type        = string
  default     = "google-sheets-dumps/"
}

variable "rfid_s3_prefix" {
  description = "S3 prefix for partitioned cold RFID JSON telemetry logs"
  type        = string
  default     = "telemetry/rfid_scans/"
}

variable "ssm_parameter_prefix" {
  description = "Base SSM Parameter Store path prefix for storing Snowflake service user keys"
  type        = string
  default     = "/solaz"
}
