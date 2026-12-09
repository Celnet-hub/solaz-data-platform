variable "project_name" {
  description = "Display name of the dbt Cloud project"
  type        = string
  default     = "Solaz Sustainable Apparel"
}

variable "dbt_project_subdirectory" {
  description = "Relative path inside the Git repository containing dbt_project.yml"
  type        = string
  default     = "dbt_solaz/solaz"
}

variable "dbt_version" {
  description = "dbt Cloud release track or version for environments (e.g., versionless)"
  type        = string
  default     = "versionless"
}

variable "git_remote_url" {
  description = "Git repository URL connected to the dbt Cloud project"
  type        = string
}

variable "github_installation_id" {
  description = "Optional GitHub App installation ID for native PR checks and Slim-CI webhooks (null uses deploy_key)"
  type        = number
  default     = null
}

variable "snowflake_account" {
  description = "Snowflake account locator/identifier (e.g., FNCWXVE-UU56570)"
  type        = string
}

variable "ssm_parameter_prefix" {
  description = "Base AWS SSM Parameter Store prefix where Snowflake dbt private keys are stored"
  type        = string
  default     = "/solaz"
}

variable "prod_branch" {
  description = "Git branch deployed by the Production dbt Cloud environment"
  type        = string
  default     = "main"
}

variable "enable_prod_environment" {
  description = "Whether to provision the PROD connection, credential, environment, and daily build job (requires environments/prod applied first)"
  type        = bool
  default     = true
}

variable "enable_slim_ci_job" {
  description = "Whether to provision the Slim-CI PR validation job on SOLAZ_DEV"
  type        = bool
  default     = true
}

variable "prod_schedule_cron" {
  description = "UTC cron schedule for the daily production dbt build (runs after Airflow 01:00 UTC ingestion)"
  type        = string
  default     = "0 2 * * *"
}

variable "private_key_wo_version" {
  description = "Increment when rotating Snowflake service user private keys in SSM to trigger write-only credential updates"
  type        = number
  default     = 1
}

variable "dev_num_threads" {
  description = "Number of concurrent dbt threads for DEV/CI runs"
  type        = number
  default     = 4
}

variable "prod_num_threads" {
  description = "Number of concurrent dbt threads for Production runs"
  type        = number
  default     = 8
}
