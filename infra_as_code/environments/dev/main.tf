module "solaz_dev" {
  source = "../../modules/snowflake"

  #   providers = {
  #     snowflake              = snowflake
  #     snowflake.accountadmin = snowflake.accountadmin
  #     aws                    = aws
  #   }

  env                 = "DEV"
  database_name       = "SOLAZ_DEV"
  warehouse_size      = "XSMALL"
  aws_account_id      = var.aws_account_id
  rfid_s3_bucket_name = "solaz-dev-rfid-telemetry"

}