terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    snowflake = {
      source = "snowflakedb/snowflake"
    }
  }
}

provider "aws" {
  region = "eu-central-1"
}

provider "snowflake" {
  organization_name        = local.snowflake.organization
  account_name             = local.snowflake.account
  user                     = local.snowflake.user
  role                     = "SYSADMIN"
  authenticator            = "SNOWFLAKE_JWT"
  private_key              = file(var.snowflake_private_key_path)
  preview_features_enabled = ["snowflake_table_resource"]
}


provider "snowflake" {
  organization_name = local.snowflake.organization
  account_name      = local.snowflake.account
  user              = "TERRAFORM_SVC"
  role              = "USERADMIN"
  alias             = "useradmin"
}