output "database_name" {
  description = "Provisioned Snowflake PROD database name"
  value       = module.solaz_prod.database_name
}

output "warehouse_name" {
  description = "Provisioned Snowflake PROD warehouse name"
  value       = module.solaz_prod.warehouse_name
}

output "schemas" {
  description = "Map of Medallion schemas provisioned in PROD"
  value       = module.solaz_prod.schemas
}

output "storage_integration_name" {
  description = "Snowflake AWS S3 storage integration name"
  value       = module.solaz_prod.storage_integration_name
}

output "aws_iam_role_arn" {
  description = "ARN of the AWS IAM role assumed by Snowflake PROD"
  value       = module.solaz_prod.aws_iam_role_arn
}

output "dbt_user_name" {
  description = "Snowflake PROD dbt service user name"
  value       = module.solaz_prod.dbt_user_name
}

output "dbt_private_key_ssm_parameter_name" {
  description = "AWS SSM Parameter Store path for the PROD dbt private key"
  value       = module.solaz_prod.dbt_private_key_ssm_parameter_name
}

output "airflow_user_name" {
  description = "Snowflake PROD Airflow service user name"
  value       = module.solaz_prod.airflow_user_name
}

output "airflow_private_key_ssm_parameter_name" {
  description = "AWS SSM Parameter Store path for the PROD Airflow private key"
  value       = module.solaz_prod.airflow_private_key_ssm_parameter_name
}
