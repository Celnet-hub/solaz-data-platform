###############################################################################
# Roles & Service Users (managed by securityadmin)
###############################################################################

#### DBT Role & Service User ####
resource "snowflake_account_role" "dbt_role" {
  provider = snowflake.securityadmin
  name     = "SOLAZ_${var.env}_DBT_ROLE"
  comment  = "Transforms data by executing dbt models and tests inside ${var.database_name}"
}

resource "snowflake_grant_account_role" "dbt_role_to_sysadmin" {
  provider         = snowflake.securityadmin
  role_name        = snowflake_account_role.dbt_role.name
  parent_role_name = "SYSADMIN"
}

resource "snowflake_service_user" "dbt_user" {
  provider          = snowflake.securityadmin
  name              = "SOLAZ_${var.env}_DBT_USER"
  default_warehouse = snowflake_warehouse.solaz_wh.name
  default_role      = snowflake_account_role.dbt_role.name
  default_namespace = snowflake_schema.medallion["INT_SILVER"].fully_qualified_name
  rsa_public_key    = local.dbt_public_key_body
  comment           = "Service user for dbt transformations in ${var.env}"
}

resource "snowflake_grant_account_role" "grants_dbt_user_to_dbt_role" {
  provider  = snowflake.securityadmin
  role_name = snowflake_account_role.dbt_role.name
  user_name = snowflake_service_user.dbt_user.name
}

#### AIRFLOW Role & Service User ####
resource "snowflake_account_role" "airflow_role" {
  provider = snowflake.securityadmin
  name     = "SOLAZ_${var.env}_AIRFLOW_ROLE"
  comment  = "Ingests raw data and orchestrates COPY INTO loads inside ${var.database_name}"
}

resource "snowflake_grant_account_role" "airflow_role_to_sysadmin" {
  provider         = snowflake.securityadmin
  role_name        = snowflake_account_role.airflow_role.name
  parent_role_name = "SYSADMIN"
}

resource "snowflake_service_user" "airflow_user" {
  provider          = snowflake.securityadmin
  name              = "SOLAZ_${var.env}_AIRFLOW_USER"
  default_warehouse = snowflake_warehouse.solaz_wh.name
  default_role      = snowflake_account_role.airflow_role.name
  default_namespace = snowflake_schema.medallion["STG_POSTGRES"].fully_qualified_name
  rsa_public_key    = local.airflow_public_key_body
  comment           = "Service user for Airflow ingestion in ${var.env}"
}

resource "snowflake_grant_account_role" "grants_airflow_user_to_airflow_role" {
  provider  = snowflake.securityadmin
  role_name = snowflake_account_role.airflow_role.name
  user_name = snowflake_service_user.airflow_user.name
}

###############################################################################
# Privileges for DBT_ROLE (Read-Only on Bronze/Staging, Read-Write on Silver/Gold)
###############################################################################

resource "snowflake_grant_privileges_to_account_role" "dbt_wh_usage" {
  provider          = snowflake.securityadmin
  privileges        = ["USAGE", "OPERATE"]
  account_role_name = snowflake_account_role.dbt_role.name

  on_account_object {
    object_type = "WAREHOUSE"
    object_name = snowflake_warehouse.solaz_wh.name
  }
}

resource "snowflake_grant_privileges_to_account_role" "dbt_db_usage" {
  provider          = snowflake.securityadmin
  privileges        = var.allow_dbt_create_schema ? ["USAGE", "CREATE SCHEMA"] : ["USAGE"]
  account_role_name = snowflake_account_role.dbt_role.name

  on_account_object {
    object_type = "DATABASE"
    object_name = snowflake_database.solaz_db.name
  }
}

# Read-only schema usage on raw/staging bronze schemas
resource "snowflake_grant_privileges_to_account_role" "dbt_staging_schema_usage" {
  for_each = local.staging_schemas

  provider          = snowflake.securityadmin
  privileges        = ["USAGE"]
  account_role_name = snowflake_account_role.dbt_role.name

  on_schema {
    schema_name = snowflake_schema.medallion[each.value].fully_qualified_name
  }
}

# Read-only SELECT on existing tables in bronze/staging schemas
resource "snowflake_grant_privileges_to_account_role" "dbt_staging_tables_select_all" {
  for_each = local.staging_schemas

  provider          = snowflake.securityadmin
  privileges        = ["SELECT"]
  account_role_name = snowflake_account_role.dbt_role.name

  on_schema_object {
    all {
      object_type_plural = "TABLES"
      in_schema          = snowflake_schema.medallion[each.value].fully_qualified_name
    }
  }

  depends_on = [
    snowflake_table.postgres_customers,
    snowflake_table.postgres_products,
    snowflake_table.postgres_orders,
    snowflake_table.google_sheets_wholesale_pos,
  ]
}

# Read-only SELECT on future tables in bronze/staging schemas
resource "snowflake_grant_privileges_to_account_role" "dbt_staging_tables_select_future" {
  for_each = local.staging_schemas

  provider          = snowflake.securityadmin
  privileges        = ["SELECT"]
  account_role_name = snowflake_account_role.dbt_role.name

  on_schema_object {
    future {
      object_type_plural = "TABLES"
      in_schema          = snowflake_schema.medallion[each.value].fully_qualified_name
    }
  }
}

# Read-only SELECT on RFID External Table
resource "snowflake_grant_privileges_to_account_role" "dbt_external_table_select" {
  provider          = snowflake.securityadmin
  privileges        = ["SELECT"]
  account_role_name = snowflake_account_role.dbt_role.name

  on_schema_object {
    object_type = "EXTERNAL TABLE"
    object_name = snowflake_external_table.inventory_rfid_scans_ext.fully_qualified_name
  }
}

# Read/Write schema privileges on Silver & Gold transformation schemas
resource "snowflake_grant_privileges_to_account_role" "dbt_transform_schemas" {
  for_each = local.transform_schemas

  provider          = snowflake.securityadmin
  privileges        = ["USAGE", "CREATE TABLE", "CREATE VIEW", "CREATE STAGE", "CREATE FILE FORMAT"]
  account_role_name = snowflake_account_role.dbt_role.name

  on_schema {
    schema_name = snowflake_schema.medallion[each.value].fully_qualified_name
  }
}

resource "snowflake_grant_privileges_to_account_role" "dbt_transform_tables_future" {
  for_each = local.transform_schemas

  provider          = snowflake.securityadmin
  privileges        = ["SELECT", "INSERT", "UPDATE", "DELETE", "TRUNCATE"]
  account_role_name = snowflake_account_role.dbt_role.name

  on_schema_object {
    future {
      object_type_plural = "TABLES"
      in_schema          = snowflake_schema.medallion[each.value].fully_qualified_name
    }
  }
}

resource "snowflake_grant_privileges_to_account_role" "dbt_transform_views_future" {
  for_each = local.transform_schemas

  provider          = snowflake.securityadmin
  privileges        = ["SELECT"]
  account_role_name = snowflake_account_role.dbt_role.name

  on_schema_object {
    future {
      object_type_plural = "VIEWS"
      in_schema          = snowflake_schema.medallion[each.value].fully_qualified_name
    }
  }
}

###############################################################################
# Privileges for AIRFLOW_ROLE (Bronze Ingestion: S3 Stages, File Formats, Tables)
###############################################################################

resource "snowflake_grant_privileges_to_account_role" "airflow_wh_usage" {
  provider          = snowflake.securityadmin
  privileges        = ["USAGE"]
  account_role_name = snowflake_account_role.airflow_role.name

  on_account_object {
    object_type = "WAREHOUSE"
    object_name = snowflake_warehouse.solaz_wh.name
  }
}

resource "snowflake_grant_privileges_to_account_role" "airflow_db_usage" {
  provider          = snowflake.securityadmin
  privileges        = ["USAGE"]
  account_role_name = snowflake_account_role.airflow_role.name

  on_account_object {
    object_type = "DATABASE"
    object_name = snowflake_database.solaz_db.name
  }
}

resource "snowflake_grant_privileges_to_account_role" "airflow_integration_usage" {
  provider          = snowflake.securityadmin
  privileges        = ["USAGE"]
  account_role_name = snowflake_account_role.airflow_role.name

  on_account_object {
    object_type = "INTEGRATION"
    object_name = snowflake_storage_integration_aws.solaz_s3_integration.name
  }
}

resource "snowflake_grant_privileges_to_account_role" "airflow_staging_schema_usage" {
  for_each = local.staging_schemas

  provider          = snowflake.securityadmin
  privileges        = ["USAGE"]
  account_role_name = snowflake_account_role.airflow_role.name

  on_schema {
    schema_name = snowflake_schema.medallion[each.value].fully_qualified_name
  }
}

resource "snowflake_grant_privileges_to_account_role" "airflow_staging_tables_all" {
  for_each = local.staging_schemas

  provider          = snowflake.securityadmin
  privileges        = ["SELECT", "INSERT", "UPDATE", "DELETE", "TRUNCATE"]
  account_role_name = snowflake_account_role.airflow_role.name

  on_schema_object {
    all {
      object_type_plural = "TABLES"
      in_schema          = snowflake_schema.medallion[each.value].fully_qualified_name
    }
  }

  depends_on = [
    snowflake_table.postgres_customers,
    snowflake_table.postgres_products,
    snowflake_table.postgres_orders,
    snowflake_table.google_sheets_wholesale_pos,
  ]
}

resource "snowflake_grant_privileges_to_account_role" "airflow_staging_tables_future" {
  for_each = local.staging_schemas

  provider          = snowflake.securityadmin
  privileges        = ["SELECT", "INSERT", "UPDATE", "DELETE", "TRUNCATE"]
  account_role_name = snowflake_account_role.airflow_role.name

  on_schema_object {
    future {
      object_type_plural = "TABLES"
      in_schema          = snowflake_schema.medallion[each.value].fully_qualified_name
    }
  }
}

resource "snowflake_grant_privileges_to_account_role" "airflow_postgres_stage_usage" {
  provider          = snowflake.securityadmin
  privileges        = ["USAGE", "READ"]
  account_role_name = snowflake_account_role.airflow_role.name

  on_schema_object {
    object_type = "STAGE"
    object_name = snowflake_stage_external_s3.s3_postgres_dumps.fully_qualified_name
  }
}
resource "snowflake_grant_privileges_to_account_role" "airflow_google_sheets_stage_usage" {
  provider          = snowflake.securityadmin
  privileges        = ["USAGE", "READ"]
  account_role_name = snowflake_account_role.airflow_role.name

  on_schema_object {
    object_type = "STAGE"
    object_name = snowflake_stage_external_s3.s3_google_sheets_dumps.fully_qualified_name
  }
}

resource "snowflake_grant_privileges_to_account_role" "airflow_rfid_stage_usage" {
  provider          = snowflake.securityadmin
  privileges        = ["USAGE", "READ"]
  account_role_name = snowflake_account_role.airflow_role.name

  on_schema_object {
    object_type = "STAGE"
    object_name = snowflake_stage_external_s3.s3_rfid_cold.fully_qualified_name
  }
}

resource "snowflake_grant_privileges_to_account_role" "airflow_postgres_file_format_usage" {
  provider          = snowflake.securityadmin
  privileges        = ["USAGE"]
  account_role_name = snowflake_account_role.airflow_role.name

  on_schema_object {
    object_type = "FILE FORMAT"
    object_name = snowflake_file_format_parquet.postgres_parquet.fully_qualified_name
  }
}

resource "snowflake_grant_privileges_to_account_role" "airflow_google_sheets_file_format_usage" {
  provider          = snowflake.securityadmin
  privileges        = ["USAGE"]
  account_role_name = snowflake_account_role.airflow_role.name

  on_schema_object {
    object_type = "FILE FORMAT"
    object_name = snowflake_file_format_parquet.google_sheets_parquet.fully_qualified_name
  }
}

resource "snowflake_grant_privileges_to_account_role" "airflow_rfid_file_format_usage" {
  provider          = snowflake.securityadmin
  privileges        = ["USAGE"]
  account_role_name = snowflake_account_role.airflow_role.name

  on_schema_object {
    object_type = "FILE FORMAT"
    object_name = snowflake_file_format_json.rfid_json_gzip.fully_qualified_name
  }
}

# Uses default SYSADMIN provider (the managed-access schema owner) so both
# ownership transfer on apply and ownership revert on destroy satisfy Snowflake's
# managed-access schema ownership rules.
resource "snowflake_grant_ownership" "airflow_external_table_ownership" {
  account_role_name   = snowflake_account_role.airflow_role.name
  outbound_privileges = "COPY"

  on {
    object_type = "EXTERNAL TABLE"
    object_name = snowflake_external_table.inventory_rfid_scans_ext.fully_qualified_name
  }

  depends_on = [snowflake_grant_account_role.airflow_role_to_sysadmin]
}
