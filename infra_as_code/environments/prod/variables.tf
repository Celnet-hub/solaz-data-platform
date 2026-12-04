variable "aws_region" {
  description = "AWS region hosting the S3 data lake, IAM roles, and SSM parameters"
  type        = string
  default     = "eu-central-1"
}

variable "snowflake_org_name" {
  description = "Snowflake organization identifier"
  type        = string
}

variable "snowflake_account_name" {
  description = "Snowflake account identifier"
  type        = string
}

variable "snowflake_user" {
  description = "Snowflake Terraform service user (granted SYSADMIN and SECURITYADMIN)"
  type        = string
  default     = "TERRAFORM_SVC"
}

variable "snowflake_warehouse" {
  description = "Active Snowflake warehouse used by Terraform for DDL operations (pass empty string on first bootstrap before SOLAZ_PROD_WH exists)"
  type        = string
  default     = "SOLAZ_PROD_WH"
}

variable "snowflake_private_key_path" {
  description = "Local or CI runner path outside the repository to the RSA private key (.p8) for SNOWFLAKE_JWT auth"
  type        = string
  sensitive   = true
}

variable "s3_bucket_name" {
  description = "Existing S3 data lake bucket hosting Postgres dumps, Google Sheets dumps, and RFID telemetry"
  type        = string
  default     = "solaz-supplychain-lake-project"
}
