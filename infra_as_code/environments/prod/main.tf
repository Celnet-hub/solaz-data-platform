module "solaz_prod" {
  source = "../../modules/snowflake"

  providers = {
    snowflake               = snowflake
    snowflake.securityadmin = snowflake.securityadmin
  }

  env                     = "PROD"
  database_name           = "SOLAZ_PROD"
  warehouse_size          = "X-SMALL"
  allow_dbt_create_schema = false
  s3_bucket_name          = var.s3_bucket_name
}
