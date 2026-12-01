data "aws_caller_identity" "current" {}

resource "snowflake_storage_integration_aws" "solaz_s3_integration" {
  name                      = "SOLAZ_S3_INTEGRATION"
  comment                   = "Storage integration for SOLAZ e-commerce data"
  enabled                   = true
  storage_provider          = "S3"
  storage_aws_role_arn      = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/SOLAZ_SNOWFLAKE_ROLE"
  storage_allowed_locations = ["s3://angel-city-health-data/"]
}

resource "snowflake_file_format_json" "json_format" {
  name              = "SOLAZ_JSON_FORMAT"
  database          = snowflake_database.solaz_db.name
  schema            = snowflake_schema.staging.name
  strip_outer_array = true
}

resource "snowflake_stage_external_s3" "solaz_s3_stage" {
  name                = "SOLAZ_RAW_DATA_STAGE"
  database            = snowflake_database.solaz_db.name
  schema              = snowflake_schema.staging.name
  storage_integration = snowflake_storage_integration_aws.solaz_s3_integration.name
  url                 = "s3://angel-city-health-data/"
  comment             = "Fully configured S3 external stage"
}