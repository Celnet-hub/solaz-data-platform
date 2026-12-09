module "solaz_dbt_cloud" {
  source = "../../modules/dbt_cloud"

  snowflake_account       = var.snowflake_account
  git_remote_url          = var.git_remote_url
  github_installation_id  = var.github_installation_id
  enable_prod_environment = var.enable_prod_environment
  prod_branch             = var.prod_branch
  prod_schedule_cron      = var.prod_schedule_cron
  private_key_wo_version  = var.private_key_wo_version
}
