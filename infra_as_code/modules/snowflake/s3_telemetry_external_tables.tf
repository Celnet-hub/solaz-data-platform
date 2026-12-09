# JSON GZIP File Format for semi-structured RFID sensor pings
resource "snowflake_file_format_json" "rfid_json_gzip" {
  database          = snowflake_database.solaz_db.name
  schema            = snowflake_schema.medallion["STG_S3_RFID"].name
  name              = "RFID_JSON_GZIP_FORMAT"
  compression       = "AUTO"
  strip_outer_array = "true"
  comment           = "JSON file format for S3 RFID telemetry"
}

# External S3 Stage pointing to s3://<bucket>/events/
resource "snowflake_stage_external_s3" "s3_rfid_cold" {
  database            = snowflake_database.solaz_db.name
  schema              = snowflake_schema.medallion["STG_S3_RFID"].name
  name                = "S3_RFID_COLD_STAGE"
  url                 = local.rfid_s3_location
  storage_integration = snowflake_storage_integration_aws.solaz_s3_integration.name
  comment             = "External stage for cold S3 RFID partitions"

  file_format {
    format_name = snowflake_file_format_json.rfid_json_gzip.fully_qualified_name
  }

  depends_on = [time_sleep.wait_for_iam_propagation]
}

# Partitioned External Table (avoids upfront Snowflake storage duplication)
resource "snowflake_external_table" "inventory_rfid_scans_ext" {
  database     = snowflake_database.solaz_db.name
  schema       = snowflake_schema.medallion["STG_S3_RFID"].name
  name         = "INVENTORY_RFID_SCANS_EXT"
  location     = "@${snowflake_stage_external_s3.s3_rfid_cold.fully_qualified_name}"
  file_format  = "FORMAT_NAME = ${snowflake_file_format_json.rfid_json_gzip.fully_qualified_name}"
  auto_refresh = false
  comment      = "Partitioned External Table over cold S3 RFID movement logs"

  column {
    name = "PARTITION_DATE"
    type = "DATE"
    as   = "TO_DATE(SPLIT_PART(SPLIT_PART(METADATA$FILENAME, 'year=', 2), '/', 1) || '-' || SPLIT_PART(SPLIT_PART(METADATA$FILENAME, 'month=', 2), '/', 1) || '-' || SPLIT_PART(SPLIT_PART(METADATA$FILENAME, 'day=', 2), '/', 1), 'YYYY-MM-DD')"
  }

  partition_by = ["PARTITION_DATE"]

  depends_on = [time_sleep.wait_for_iam_propagation]
}
