variable "aws_region" {
  description = "AWS region where SSM Parameter Store holds Snowflake service user keys"
  type        = string
  default     = "eu-central-1"
}

variable "dbt_cloud_account_id" {
  description = "Numeric dbt Cloud account ID"
  type        = number
}

variable "dbt_cloud_token" {
  description = "dbt Cloud API token (Personal Access Token or Service Token)"
  type        = string
  sensitive   = true
}

variable "dbt_cloud_host_url" {
  description = "dbt Cloud API host URL (US default: https://cloud.getdbt.com/api)"
  type        = string
  default     = "https://cloud.getdbt.com/api"
}

variable "snowflake_account" {
  description = "Snowflake account locator/identifier (e.g., FNCWXVE-UU56570)"
  type        = string
}

variable "git_remote_url" {
  description = "GitHub repository URL for Solaz Data Platform"
  type        = string
}

variable "github_installation_id" {
  description = "Optional GitHub App installation ID for native PR checks and Slim-CI webhooks (null uses deploy_key)"
  type        = number
  default     = null
}

variable "enable_prod_environment" {
  description = "Enable once infra_as_code/environments/prod has been applied and /solaz/prod/snowflake/dbt/private_key exists in SSM"
  type        = bool
  default     = false
}

variable "prod_branch" {
  description = "Git branch tracked by the Production dbt Cloud environment"
  type        = string
  default     = "main"
}

variable "prod_schedule_cron" {
  description = "UTC cron schedule for the daily production dbt build"
  type        = string
  default     = "0 2 * * *"
}

variable "private_key_wo_version" {
  description = "Increment when rotating Snowflake dbt private keys in SSM"
  type        = number
  default     = 1
}
