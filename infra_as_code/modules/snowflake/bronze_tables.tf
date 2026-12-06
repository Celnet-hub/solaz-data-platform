# Parquet File Format for Airflow PostgreSQL S3 dumps
resource "snowflake_file_format_parquet" "postgres_parquet" {
  database    = snowflake_database.solaz_db.name
  schema      = snowflake_schema.medallion["STG_POSTGRES"].name
  name        = "POSTGRES_PARQUET_FORMAT"
  compression = "SNAPPY"
  comment     = "Parquet file format for structured PostgreSQL dumps landed in S3 by Airflow"
}

# External S3 Stage pointing to s3://<bucket>/postgres-dumps/
resource "snowflake_stage_external_s3" "s3_postgres_dumps" {
  database            = snowflake_database.solaz_db.name
  schema              = snowflake_schema.medallion["STG_POSTGRES"].name
  name                = "S3_POSTGRES_STAGE"
  url                 = local.postgres_s3_location
  storage_integration = snowflake_storage_integration_aws.solaz_s3_integration.name
  comment             = "External stage for declarative COPY INTO loads from PostgreSQL S3 exports"

  file_format {
    format_name = snowflake_file_format_parquet.postgres_parquet.fully_qualified_name
  }

  depends_on = [time_sleep.wait_for_iam_propagation]
}

# Parquet File Format for Airflow Google Sheets S3 dumps
resource "snowflake_file_format_parquet" "google_sheets_parquet" {
  database    = snowflake_database.solaz_db.name
  schema      = snowflake_schema.medallion["STG_GOOGLE_SHEETS"].name
  name        = "GOOGLE_SHEETS_PARQUET_FORMAT"
  compression = "SNAPPY"
  comment     = "Parquet file format for structured Google Sheets dumps landed in S3 by Airflow"
}

# External S3 Stage pointing to s3://<bucket>/google-sheets-dumps/
resource "snowflake_stage_external_s3" "s3_google_sheets_dumps" {
  database            = snowflake_database.solaz_db.name
  schema              = snowflake_schema.medallion["STG_GOOGLE_SHEETS"].name
  name                = "S3_GOOGLE_SHEETS_STAGE"
  url                 = local.google_sheets_s3_location
  storage_integration = snowflake_storage_integration_aws.solaz_s3_integration.name
  comment             = "External stage for declarative COPY INTO loads from Google Sheets S3 exports"

  file_format {
    format_name = snowflake_file_format_parquet.google_sheets_parquet.fully_qualified_name
  }

  depends_on = [time_sleep.wait_for_iam_propagation]
}


# Bronze Table: STG_POSTGRES.CUSTOMERS (matches PostgreSQL dim_customers)
resource "snowflake_table" "postgres_customers" {
  database = snowflake_database.solaz_db.name
  schema   = snowflake_schema.medallion["STG_POSTGRES"].name
  name     = "CUSTOMERS"
  comment  = "Raw landing table for D2C shopper and B2B wholesale partner accounts"

  column {
    name = "CUSTOMER_ID"
    type = "VARCHAR(16777216)"
  }
  column {
    name = "REGISTRATION_DATE"
    type = "VARCHAR(16777216)"
  }
  column {
    name = "CUSTOMER_TIER"
    type = "VARCHAR(16777216)"
  }
  column {
    name = "COUNTRY_CODE"
    type = "VARCHAR(16777216)"
  }
  column {
    name = "PREFERRED_LANGUAGE"
    type = "VARCHAR(16777216)"
  }
  column {
    name = "IS_ACTIVE"
    type = "BOOLEAN"
  }
  column {
    name = "_LOADED_AT"
    type = "TIMESTAMP_NTZ(9)"

    default {
      expression = "CURRENT_TIMESTAMP()"
    }
  }
  column {
    name = "_SOURCE_FILE_NAME"
    type = "VARCHAR(16777216)"
  }
}

# Bronze Table: STG_POSTGRES.PRODUCTS (matches PostgreSQL dim_products)
resource "snowflake_table" "postgres_products" {
  database = snowflake_database.solaz_db.name
  schema   = snowflake_schema.medallion["STG_POSTGRES"].name
  name     = "PRODUCTS"
  comment  = "Raw landing table for Solaz SKU catalog and baseline manufacturing costs"

  column {
    name = "SKU_ID"
    type = "VARCHAR(16777216)"
  }
  column {
    name = "PRODUCT_NAME"
    type = "VARCHAR(16777216)"
  }
  column {
    name = "CATEGORY"
    type = "VARCHAR(16777216)"
  }
  column {
    name = "UPCYCLED_MATERIAL_TYPE"
    type = "VARCHAR(16777216)"
  }
  column {
    name = "MANUFACTURING_COST_EUR"
    type = "NUMBER(12, 2)"
  }
  column {
    name = "RETAIL_MSRP_EUR"
    type = "NUMBER(12, 2)"
  }
  column {
    name = "_LOADED_AT"
    type = "TIMESTAMP_NTZ(9)"

    default {
      expression = "CURRENT_TIMESTAMP()"
    }
  }
  column {
    name = "_SOURCE_FILE_NAME"
    type = "VARCHAR(16777216)"
  }
}

# Bronze Table: STG_POSTGRES.ORDERS (matches PostgreSQL app_orders)
resource "snowflake_table" "postgres_orders" {
  database = snowflake_database.solaz_db.name
  schema   = snowflake_schema.medallion["STG_POSTGRES"].name
  name     = "ORDERS"
  comment  = "Raw landing table for digital D2C e-commerce orders"

  column {
    name = "TRANSACTION_ID"
    type = "VARCHAR(16777216)"
  }
  column {
    name = "SKU_ID"
    type = "VARCHAR(16777216)"
  }
  column {
    name = "CUSTOMER_ID"
    type = "VARCHAR(16777216)"
  }
  column {
    name = "TRANSACTION_TIMESTAMP"
    type = "VARCHAR(16777216)"
  }
  column {
    name = "SALES_CHANNEL"
    type = "VARCHAR(16777216)"
  }
  column {
    name = "UNITS_SOLD"
    type = "NUMBER(38, 0)"
  }
  column {
    name = "GROSS_REVENUE_EUR"
    type = "NUMBER(12, 2)"
  }
  column {
    name = "PROMOTIONAL_DISCOUNT_EUR"
    type = "NUMBER(12, 2)"
  }
  column {
    name = "SHRINKAGE_WRITEOFF_EUR"
    type = "NUMBER(12, 2)"
  }
  column {
    name = "NET_REVENUE_EUR"
    type = "NUMBER(12, 2)"
  }
  column {
    name = "_LOADED_AT"
    type = "TIMESTAMP_NTZ(9)"

    default {
      expression = "CURRENT_TIMESTAMP()"
    }
  }
  column {
    name = "_SOURCE_FILE_NAME"
    type = "VARCHAR(16777216)"
  }
}

# Bronze Table: STG_GOOGLE_SHEETS.WHOLESALE_POS_LEDGER
resource "snowflake_table" "google_sheets_wholesale_pos" {
  database = snowflake_database.solaz_db.name
  schema   = snowflake_schema.medallion["STG_GOOGLE_SHEETS"].name
  name     = "WHOLESALE_POS_LEDGER"
  comment  = "Raw landing table for daily B2B wholesale orders, POS price overrides, influencer giveaways, and shrinkage write-offs"

  column {
    name = "TRANSACTION_ID"
    type = "VARCHAR(16777216)"
  }
  column {
    name = "SKU_ID"
    type = "VARCHAR(16777216)"
  }
  column {
    name = "CUSTOMER_ID"
    type = "VARCHAR(16777216)"
  }
  column {
    name = "TRANSACTION_TIMESTAMP"
    type = "VARCHAR(16777216)"
  }
  column {
    name = "SALES_CHANNEL"
    type = "VARCHAR(16777216)"
  }
  column {
    name = "UNITS_SOLD"
    type = "VARCHAR(16777216)"
  }
  column {
    name = "GROSS_REVENUE_EUR"
    type = "VARCHAR(16777216)"
  }
  column {
    name = "PROMOTIONAL_DISCOUNT_EUR"
    type = "VARCHAR(16777216)"
  }
  column {
    name = "SHRINKAGE_WRITEOFF_EUR"
    type = "VARCHAR(16777216)"
  }
  column {
    name = "NET_REVENUE_EUR"
    type = "VARCHAR(16777216)"
  }
  column {
    name = "NOTES"
    type = "VARCHAR(16777216)"
  }
  column {
    name = "_LOADED_AT"
    type = "TIMESTAMP_NTZ(9)"

    default {
      expression = "CURRENT_TIMESTAMP()"
    }
  }
  column {
    name = "_SOURCE_FILE_NAME"
    type = "VARCHAR(16777216)"
  }
}
