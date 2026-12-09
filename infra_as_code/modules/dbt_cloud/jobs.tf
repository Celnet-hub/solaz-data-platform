resource "dbtcloud_job" "prod_daily_build" {
  count = var.enable_prod_environment ? 1 : 0

  project_id           = dbtcloud_project.solaz.id
  environment_id       = dbtcloud_environment.prod[0].environment_id
  name                 = "Daily Production Build"
  target_name          = "prod"
  num_threads          = var.prod_num_threads
  execute_steps        = ["dbt source freshness", "dbt build"]
  generate_docs        = true
  run_generate_sources = true
  is_active            = true
  schedule_type        = "custom_cron"
  schedule_cron        = var.prod_schedule_cron

  triggers = {
    schedule             = true
    github_webhook       = false
    git_provider_webhook = false
    on_merge             = false
  }
}

resource "dbtcloud_job" "slim_ci" {
  count = var.enable_slim_ci_job ? 1 : 0

  project_id               = dbtcloud_project.solaz.id
  environment_id           = dbtcloud_environment.ci.environment_id
  name                     = "Slim CI - PR Validation"
  target_name              = "ci"
  num_threads              = var.dev_num_threads
  deferring_environment_id = var.enable_prod_environment ? dbtcloud_environment.prod[0].environment_id : null
  execute_steps            = var.enable_prod_environment ? ["dbt build --select state:modified+ --fail-fast"] : ["dbt build --fail-fast"]
  generate_docs            = false
  run_generate_sources     = false
  is_active                = true

  triggers = {
    github_webhook       = var.github_installation_id != null
    git_provider_webhook = false
    schedule             = false
    on_merge             = false
  }
}
