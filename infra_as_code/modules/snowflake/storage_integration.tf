data "aws_caller_identity" "current" {}

resource "snowflake_storage_integration_aws" "solaz_s3_integration" {
  name                 = "SOLAZ_S3_INTEGRATION"
  comment              = "Storage integration for SOLAZ e-commerce data"
  enabled              = true
  storage_provider     = "S3"
  storage_aws_role_arn = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/SOLAZ_SNOWFLAKE_ROLE"
  storage_allowed_locations = ["s3://${local.solaz_s3_bucket}",
  "s3://${local.solaz_s3_bucket}/postgres-dumps/", "s3://${local.solaz_s3_bucket}/google-sheets-dumps/"]
}
