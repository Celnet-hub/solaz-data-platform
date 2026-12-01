#### DBT Role and User ####
resource "snowflake_account_role" "dbt_role" {
  name    = "SOLAZ_${var.env}_DBT_ROLE"
  comment = "transforms data by executing dbt models and tests inside ${var.database_name}"
}

resource "snowflake_grant_account_role" "dbt_role_to_sysadmin" {
  role_name        = snowflake_account_role.dbt_role.name
  parent_role_name = "SYSADMIN"
}

resource "snowflake_user" "dbt_user" {
  provider          = snowflake.useradmin
  name              = "SOLAZ_${var.env}_DBT_USER"
  default_warehouse = snowflake_warehouse.solaz_wh.name
  default_role      = snowflake_account_role.dbt_role.name
  default_namespace = "${snowflake_database.solaz_db.name}.${snowflake_schema.staging.fully_qualified_name}"
  rsa_public_key    = substr(tls_private_key.dbt_key.public_key_pem, 27, 398)
}

resource "snowflake_grant_account_role" "grants_dbt_user_to_dbt_role" {
  provider  = snowflake.useradmin
  role_name = snowflake_account_role.dbt_role.name
  user_name = snowflake_user.dbt_user.name
}


##### AIRFLOW Role and User ####
resource "snowflake_account_role" "airflow_role" {
  name    = "SOLAZ_${var.env}_AIRFLOW_ROLE"
  comment = "manages Airflow tasks and workflows inside ${var.database_name}"
}

resource "snowflake_grant_account_role" "airflow_role_to_sysadmin" {
  role_name        = snowflake_account_role.airflow_role.name
  parent_role_name = "SYSADMIN"
}

resource "snowflake_user" "airflow_user" {
  provider          = snowflake.useradmin
  name              = "SOLAZ_${var.env}_AIRFLOW_USER"
  default_warehouse = snowflake_warehouse.solaz_wh.name
  default_role      = snowflake_account_role.airflow_role.name
  default_namespace = "${snowflake_database.solaz_db.name}.${snowflake_schema.staging.fully_qualified_name}"
  rsa_public_key    = substr(tls_private_key.airflow_key.public_key_pem, 27, 398)
}

resource "snowflake_grant_account_role" "grants_airflow_user_to_airflow_role" {
  provider  = snowflake.useradmin
  role_name = snowflake_account_role.airflow_role.name
  user_name = snowflake_user.airflow_user.name
}


###### Privileges ######

resource "snowflake_grant_privileges_to_account_role" "db_usage" {
  privileges        = ["USAGE", "CREATE SCHEMA"]
  account_role_name = snowflake_account_role.dbt_role.name

  on_account_object {
    object_type = "DATABASE"
    object_name = snowflake_database.solaz_db.name
  }
}

resource "snowflake_grant_privileges_to_account_role" "schema_all" {
  for_each = snowflake_schema.medallion

  privileges        = ["USAGE", "CREATE TABLE", "CREATE VIEW", "CREATE STAGE", "CREATE FILE FORMAT"]
  account_role_name = snowflake_account_role.dbt_role.name

  on_schema {
    schema_name = each.value.fully_qualified_name
  }
}

resource "snowflake_grant_privileges_to_account_role" "wh_usage" {
  privileges        = ["USAGE", "OPERATE"]
  account_role_name = snowflake_account_role.dbt_role.name

  on_account_object {
    object_type = "WAREHOUSE"
    object_name = snowflake_warehouse.solaz_wh.name
  }
}

resource "snowflake_grant_privileges_to_account_role" "integration_usage" {
  provider          = snowflake.accountadmin
  privileges        = ["USAGE"]
  account_role_name = snowflake_account_role.dbt_role.name

  on_account_object {
    object_type = "INTEGRATION"
    object_name = snowflake_storage_integration.s3_rfid.name
  }
}

resource "snowflake_grant_privileges_to_account_role" "stage_usage" {
  privileges        = ["USAGE", "READ"]
  account_role_name = snowflake_account_role.dbt_role.name

  on_schema_object {
    object_type = "STAGE"
    object_name = "${snowflake_database.solaz_db.name}.${snowflake_schema.medallion["STG_S3_RFID"].name}.${snowflake_stage.s3_rfid_cold.name}"
  }
}

resource "snowflake_grant_privileges_to_account_role" "external_table_select" {
  privileges        = ["SELECT"]
  account_role_name = snowflake_account_role.dbt_role.name

  on_schema_object {
    object_type = "EXTERNAL TABLE"
    object_name = "${snowflake_database.solaz_db.name}.${snowflake_schema.medallion["STG_S3_RFID"].name}.${snowflake_external_table.inventory_rfid_scans_ext.name}"
  }
}



####### Permissions for AIRFLOW_ROLE #######

# Grant usage on the warehouse
resource "snowflake_grant_privileges_to_account_role" "grant_usage_warehouse_to_airflow_role" {
  provider          = snowflake.useradmin
  privileges        = ["USAGE"]
  account_role_name = snowflake_account_role.airflow_role.name
  on_account_object {
    object_type = "WAREHOUSE"
    object_name = snowflake_warehouse.solaz_wh.name
  }
}

# Grant usage on the database
resource "snowflake_grant_privileges_to_account_role" "grant_usage_solaz_db_to_airflow_role" {
  provider          = snowflake.useradmin
  privileges        = ["USAGE"]
  account_role_name = snowflake_account_role.airflow_role.name
  on_account_object {
    object_type = "DATABASE"
    object_name = snowflake_database.solaz_db.name
  }
}


# Grant usage on the S3 RFID, PostgreSQL and Google Sheets staging schemas
resource "snowflake_grant_privileges_to_account_role" "grant_usage_other_staging_schemas_to_airflow_role" {
  for_each = toset(["STG_POSTGRES", "STG_GOOGLE_SHEETS", "STG_S3_RFID"])

  provider          = snowflake.useradmin
  privileges        = ["USAGE"]
  account_role_name = snowflake_account_role.airflow_role.name
  on_schema {
    schema_name = snowflake_schema.medallion[each.value].fully_qualified_name
  }
}


# Grant select and insert on all existing tables in the PostgreSQL, Google Sheets, and S3 RFID staging schemas
resource "snowflake_grant_privileges_to_account_role" "grant_select_insert_on_other_staging_tables_to_airflow_role" {
  for_each = toset(["STG_POSTGRES", "STG_GOOGLE_SHEETS", "STG_S3_RFID"])

  provider          = snowflake.useradmin
  privileges        = ["SELECT", "INSERT"]
  account_role_name = snowflake_account_role.airflow_role.name
  on_schema_object {
    all {
      object_type_plural = "TABLES"
      in_schema          = snowflake_schema.medallion[each.value].fully_qualified_name
    }
  }
}


# Grant select and insert on future tables in the PostgreSQL and Google Sheets staging schemas
resource "snowflake_grant_privileges_to_account_role" "grant_select_insert_on_future_other_staging_tables_to_airflow_role" {
  for_each = toset(["STG_POSTGRES", "STG_GOOGLE_SHEETS", "STG_S3_RFID"])

  provider          = snowflake.useradmin
  privileges        = ["SELECT", "INSERT"]
  account_role_name = snowflake_account_role.airflow_role.name
  on_schema_object {
    future {
      object_type_plural = "TABLES"
      in_schema          = snowflake_schema.medallion[each.value].fully_qualified_name
    }
  }
}

# Grant usage on the raw data external stage
resource "snowflake_grant_privileges_to_account_role" "grant_usage_stage_to_airflow_role" {
  provider          = snowflake.useradmin
  privileges        = ["USAGE"]
  account_role_name = snowflake_account_role.airflow_role.name
  on_schema_object {
    object_type = "STAGE"
    object_name = "${snowflake_schema.medallion["STG_S3_RFID"].fully_qualified_name}.${snowflake_stage_external_s3.solaz_s3_stage.name}"
  }
}
