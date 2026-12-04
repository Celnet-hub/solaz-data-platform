output "database_name" {
  description = "Provisioned Snowflake DEV database name"
  value       = module.solaz_dev.database_name
}

output "warehouse_name" {
  description = "Provisioned Snowflake DEV warehouse name"
  value       = module.solaz_dev.warehouse_name
}

output "schemas" {
  description = "Map of Medallion schemas provisioned in DEV"
  value       = module.solaz_dev.schemas
}

output "storage_integration_name" {
  description = "Snowflake AWS S3 storage integration name"
  value       = module.solaz_dev.storage_integration_name
}

output "aws_iam_role_arn" {
  description = "ARN of the AWS IAM role assumed by Snowflake DEV"
  value       = module.solaz_dev.aws_iam_role_arn
}

output "dbt_user_name" {
  description = "Snowflake DEV dbt service user name"
  value       = module.solaz_dev.dbt_user_name
}

output "dbt_private_key_ssm_parameter_name" {
  description = "AWS SSM Parameter Store path for the DEV dbt private key"
  value       = module.solaz_dev.dbt_private_key_ssm_parameter_name
}

output "airflow_user_name" {
  description = "Snowflake DEV Airflow service user name"
  value       = module.solaz_dev.airflow_user_name
}

output "airflow_private_key_ssm_parameter_name" {
  description = "AWS SSM Parameter Store path for the DEV Airflow private key"
  value       = module.solaz_dev.airflow_private_key_ssm_parameter_name
}
