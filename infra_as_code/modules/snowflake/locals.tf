locals {
  env_lower = lower(var.env)

  aws_iam_role_name = "solaz-${local.env_lower}-snowflake-s3-role"
  aws_iam_role_arn  = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${local.aws_iam_role_name}"

  postgres_s3_location      = "s3://${var.s3_bucket_name}/${var.postgres_s3_prefix}"
  google_sheets_s3_location = "s3://${var.s3_bucket_name}/${var.google_sheets_s3_prefix}"
  rfid_s3_location          = "s3://${var.s3_bucket_name}/${var.rfid_s3_prefix}"

  staging_schemas   = toset(["STG_POSTGRES", "STG_S3_RFID", "STG_GOOGLE_SHEETS"])
  transform_schemas = toset(["INT_SILVER", "MART_GOLD"])

  # Strip PEM header/footer and newlines cleanly for Snowflake RSA_PUBLIC_KEY
  dbt_public_key_body     = trimspace(replace(replace(tls_private_key.dbt_key.public_key_pem, "/-----(BEGIN|END) PUBLIC KEY-----/", ""), "\n", ""))
  airflow_public_key_body = trimspace(replace(replace(tls_private_key.airflow_key.public_key_pem, "/-----(BEGIN|END) PUBLIC KEY-----/", ""), "\n", ""))
}
