module "solaz_dev" {
  source = "../../modules/snowflake"

  providers = {
    snowflake               = snowflake
    snowflake.securityadmin = snowflake.securityadmin
  }

  env                     = "DEV"
  database_name           = "SOLAZ_DEV"
  warehouse_size          = "X-SMALL"
  allow_dbt_create_schema = true
  s3_bucket_name          = var.s3_bucket_name
}
