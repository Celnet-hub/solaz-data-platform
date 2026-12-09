data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

ephemeral "aws_ssm_parameter" "dev_dbt_private_key" {
  arn             = "arn:aws:ssm:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:parameter${var.ssm_parameter_prefix}/dev/snowflake/dbt/private_key"
  with_decryption = true
}

ephemeral "aws_ssm_parameter" "prod_dbt_private_key" {
  count           = var.enable_prod_environment ? 1 : 0
  arn             = "arn:aws:ssm:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:parameter${var.ssm_parameter_prefix}/prod/snowflake/dbt/private_key"
  with_decryption = true
}

resource "dbtcloud_project" "solaz" {
  name                     = var.project_name
  dbt_project_subdirectory = var.dbt_project_subdirectory
}

resource "dbtcloud_repository" "solaz_repo" {
  project_id             = dbtcloud_project.solaz.id
  remote_url             = var.git_remote_url
  git_clone_strategy     = var.github_installation_id != null ? "github_app" : "deploy_key"
  github_installation_id = var.github_installation_id
}

resource "dbtcloud_project_repository" "solaz_project_repo" {
  project_id    = dbtcloud_project.solaz.id
  repository_id = dbtcloud_repository.solaz_repo.repository_id
}

resource "dbtcloud_global_connection" "snowflake_dev" {
  name = "Solaz Snowflake DEV"

  snowflake = {
    account   = var.snowflake_account
    database  = "SOLAZ_DEV"
    warehouse = "SOLAZ_DEV_WH"
    role      = "SOLAZ_DEV_DBT_ROLE"
  }
}

resource "dbtcloud_global_connection" "snowflake_prod" {
  count = var.enable_prod_environment ? 1 : 0

  name = "Solaz Snowflake PROD"

  snowflake = {
    account   = var.snowflake_account
    database  = "SOLAZ_PROD"
    warehouse = "SOLAZ_PROD_WH"
    role      = "SOLAZ_PROD_DBT_ROLE"
  }
}

resource "dbtcloud_snowflake_credential" "dev" {
  project_id             = dbtcloud_project.solaz.id
  auth_type              = "keypair"
  user                   = "SOLAZ_DEV_DBT_USER"
  schema                 = "INT_SILVER"
  num_threads            = var.dev_num_threads
  private_key_wo         = ephemeral.aws_ssm_parameter.dev_dbt_private_key.value
  private_key_wo_version = var.private_key_wo_version
}

resource "dbtcloud_snowflake_credential" "prod" {
  count = var.enable_prod_environment ? 1 : 0

  project_id             = dbtcloud_project.solaz.id
  auth_type              = "keypair"
  user                   = "SOLAZ_PROD_DBT_USER"
  schema                 = "INT_SILVER"
  num_threads            = var.prod_num_threads
  private_key_wo         = ephemeral.aws_ssm_parameter.prod_dbt_private_key[0].value
  private_key_wo_version = var.private_key_wo_version
}

resource "dbtcloud_environment" "dev" {
  project_id    = dbtcloud_project.solaz.id
  name          = "Development"
  type          = "development"
  dbt_version   = var.dbt_version
  connection_id = dbtcloud_global_connection.snowflake_dev.id
}

resource "dbtcloud_environment" "ci" {
  project_id      = dbtcloud_project.solaz.id
  name            = "CI (SOLAZ_DEV)"
  type            = "deployment"
  deployment_type = "staging"
  dbt_version     = var.dbt_version
  connection_id   = dbtcloud_global_connection.snowflake_dev.id
  credential_id   = dbtcloud_snowflake_credential.dev.credential_id
}

resource "dbtcloud_environment" "prod" {
  count = var.enable_prod_environment ? 1 : 0

  project_id        = dbtcloud_project.solaz.id
  name              = "Production (SOLAZ_PROD)"
  type              = "deployment"
  deployment_type   = "production"
  dbt_version       = var.dbt_version
  connection_id     = dbtcloud_global_connection.snowflake_prod[0].id
  credential_id     = dbtcloud_snowflake_credential.prod[0].credential_id
  use_custom_branch = true
  custom_branch     = var.prod_branch
}
