###############################################################################
# Service User RSA Key Pairs & AWS SSM Parameter Store Storage
###############################################################################

resource "tls_private_key" "dbt_key" {
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "tls_private_key" "airflow_key" {
  algorithm = "RSA"
  rsa_bits  = 2048
}

# Store PKCS#8 PEM private keys as encrypted SecureString parameters in AWS SSM
resource "aws_ssm_parameter" "dbt_private_key" {
  name        = "${var.ssm_parameter_prefix}/${local.env_lower}/snowflake/dbt/private_key"
  description = "PKCS#8 RSA private key for Snowflake service user SOLAZ_${var.env}_DBT_USER"
  type        = "SecureString"
  value       = tls_private_key.dbt_key.private_key_pem_pkcs8
}

resource "aws_ssm_parameter" "airflow_private_key" {
  name        = "${var.ssm_parameter_prefix}/${local.env_lower}/snowflake/airflow/private_key"
  description = "PKCS#8 RSA private key for Snowflake service user SOLAZ_${var.env}_AIRFLOW_USER"
  type        = "SecureString"
  value       = tls_private_key.airflow_key.private_key_pem_pkcs8
}
