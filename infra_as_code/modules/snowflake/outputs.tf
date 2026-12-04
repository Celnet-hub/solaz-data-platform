output "database_name" {
  description = "Provisioned Snowflake database name"
  value       = snowflake_database.solaz_db.name
}

output "warehouse_name" {
  description = "Provisioned Snowflake compute warehouse name"
  value       = snowflake_warehouse.solaz_wh.name
}

output "schemas" {
  description = "Map of Medallion schemas provisioned in Snowflake"
  value       = { for k, v in snowflake_schema.medallion : k => v.fully_qualified_name }
}

output "storage_integration_name" {
  description = "Snowflake AWS S3 storage integration name"
  value       = snowflake_storage_integration_aws.solaz_s3_integration.name
}

output "storage_integration_aws_iam_user_arn" {
  description = "Snowflake-generated AWS IAM user ARN trusted by the AWS IAM role"
  value       = snowflake_storage_integration_aws.solaz_s3_integration.describe_output[0].iam_user_arn
}

output "storage_integration_aws_external_id" {
  description = "Snowflake-generated AWS External ID used in the IAM role trust policy"
  value       = snowflake_storage_integration_aws.solaz_s3_integration.describe_output[0].external_id
  sensitive   = true
}

output "aws_iam_role_arn" {
  description = "ARN of the AWS IAM role assumed by Snowflake for S3 access"
  value       = aws_iam_role.snowflake_s3.arn
}

output "dbt_role_name" {
  description = "Snowflake role name for dbt transformations"
  value       = snowflake_account_role.dbt_role.name
}

output "dbt_user_name" {
  description = "Snowflake service user name for dbt"
  value       = snowflake_service_user.dbt_user.name
}

output "dbt_private_key_ssm_parameter_name" {
  description = "AWS SSM Parameter Store path containing the dbt service user PKCS#8 private key"
  value       = aws_ssm_parameter.dbt_private_key.name
}

output "airflow_role_name" {
  description = "Snowflake role name for Airflow ingestion"
  value       = snowflake_account_role.airflow_role.name
}

output "airflow_user_name" {
  description = "Snowflake service user name for Airflow"
  value       = snowflake_service_user.airflow_user.name
}

output "airflow_private_key_ssm_parameter_name" {
  description = "AWS SSM Parameter Store path containing the Airflow service user PKCS#8 private key"
  value       = aws_ssm_parameter.airflow_private_key.name
}
