module "solaz_prod" {
  source = "../../modules/snowflake"

  env                 = "PROD"
  database_name       = "SOLAZ_PROD"
  warehouse_size      = "SMALL"
  aws_account_id      = var.aws_account_id
  rfid_s3_bucket_name = "solaz-prod-rfid-telemetry"
}