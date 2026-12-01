variable "env" {
  description = "Environment prefix (DEV or PROD)"
  type        = string
}

variable "database_name" {
  description = "Snowflake database name (SOLAZ_DEV or SOLAZ_PROD)"
  type        = string
}

variable "create_prod_warehouses" {
  description = "Provision dedicated INGEST and REPORTING warehouses (true for PROD)"
  type        = bool
  default     = false
}

variable "medallion_schemas" {
  description = "Medallion architecture schemas per source system and layer"
  type        = list(string)
  default = [
    "STG_POSTGRES",
    "STG_S3_RFID",
    "STG_GOOGLE_SHEETS",
    "INT_SILVER",
    "MART_GOLD"
  ]
}

variable "warehouse_size" {
  description = "Virtual warehouse size for the environment"
  type        = string
  default     = "XSMALL"
}

variable "aws_account_id" {
  description = "AWS Account ID hosting the S3 RFID telemetry bucket"
  type        = string
}

variable "rfid_s3_bucket_name" {
  description = "S3 bucket name for cold RFID JSON logs (e.g., solaz-prod-rfid-telemetry)"
  type        = string
}

variable "postgres_s3_bucket_name" {
  description = "S3 bucket name for PostgreSQL dumps (e.g., solaz-prod-postgres-dumps)"
  type        = string
}