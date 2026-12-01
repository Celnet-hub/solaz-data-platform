locals {
  env_lower         = lower(var.env)
  aws_iam_role_name = "solaz-${local.env_lower}-snowflake-s3-rfid-role"
  aws_iam_role_arn  = "arn:aws:iam::${var.aws_account_id}:role/${local.aws_iam_role_name}"
  rfid_s3_location  = "s3://${var.rfid_s3_bucket_name}/events/"
}

# 1. Snowflake Storage Integration (requires ACCOUNTADMIN provider alias)
resource "snowflake_storage_integration" "s3_rfid" {
  provider = snowflake.accountadmin

  name                      = "SOLAZ_${var.env}_S3_RFID_INT"
  type                      = "EXTERNAL_STAGE"
  enabled                   = true
  storage_provider          = "S3"
  storage_aws_role_arn      = local.aws_iam_role_arn
  storage_allowed_locations = [local.rfid_s3_location]
  comment                   = "Storage integration for cold S3 RFID telemetry (${var.env})"
}

# 2. Least-Privilege AWS IAM Policy scoped strictly to the RFID prefix
resource "aws_iam_policy" "snowflake_s3_rfid_read" {
  name        = "solaz-${local.env_lower}-snowflake-s3-rfid-read"
  description = "Allows Snowflake ${var.env} to list and read partitioned RFID JSON logs"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:GetObjectVersion"
        ]
        Resource = "arn:aws:s3:::${var.rfid_s3_bucket_name}/events/*"
      },
      {
        Effect   = "Allow"
        Action   = ["s3:ListBucket"]
        Resource = "arn:aws:s3:::${var.rfid_s3_bucket_name}"
        Condition = {
          StringLike = {
            "s3:prefix" = ["events/*"]
          }
        }
      }
    ]
  })
}

# 3. AWS IAM Role trusting Snowflake's generated IAM User ARN & External ID
resource "aws_iam_role" "snowflake_s3_rfid" {
  name = local.aws_iam_role_name

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          AWS = snowflake_storage_integration.s3_rfid.storage_aws_iam_user_arn
        }
        Action = "sts:AssumeRole"
        Condition = {
          StringEquals = {
            "sts:ExternalId" = snowflake_storage_integration.s3_rfid.storage_aws_external_id
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "snowflake_s3_rfid_attach" {
  role       = aws_iam_role.snowflake_s3_rfid.name
  policy_arn = aws_iam_policy.snowflake_s3_rfid_read.arn
}

# 4. JSON GZIP File Format for semi-structured RFID sensor pings
resource "snowflake_file_format" "rfid_json_gzip" {
  database          = snowflake_database.this.name
  schema            = snowflake_schema.medallion["RAW_S3_RFID"].name
  name              = "RFID_JSON_GZIP_FORMAT"
  format_type       = "JSON"
  compression       = "GZIP"
  strip_outer_array = true
  comment           = "File format for compressed S3 RFID JSON telemetry"
}

# 5. External Stage pointing to s3://<bucket>/events/
resource "snowflake_stage" "s3_rfid_cold" {
  database            = snowflake_database.this.name
  schema              = snowflake_schema.medallion["RAW_S3_RFID"].name
  name                = "S3_RFID_COLD_STAGE"
  url                 = local.rfid_s3_location
  storage_integration = snowflake_storage_integration.s3_rfid.name
  file_format         = "FORMAT_NAME = ${snowflake_database.this.name}.${snowflake_schema.medallion["RAW_S3_RFID"].name}.${snowflake_file_format.rfid_json_gzip.name}"
  comment             = "External stage for cold S3 RFID partitions"

  depends_on = [aws_iam_role_policy_attachment.snowflake_s3_rfid_attach]
}

# 6. Partitioned External Table (avoids upfront Snowflake storage duplication)
resource "snowflake_external_table" "inventory_rfid_scans_ext" {
  database     = snowflake_database.this.name
  schema       = snowflake_schema.medallion["RAW_S3_RFID"].name
  name         = "INVENTORY_RFID_SCANS_EXT"
  location     = "@${snowflake_database.this.name}.${snowflake_schema.medallion["RAW_S3_RFID"].name}.${snowflake_stage.s3_rfid_cold.name}"
  file_format  = "FORMAT_NAME = ${snowflake_database.this.name}.${snowflake_schema.medallion["RAW_S3_RFID"].name}.${snowflake_file_format.rfid_json_gzip.name}"
  auto_refresh = false
  comment      = "Partitioned External Table over cold S3 RFID movement logs"

  column {
    name = "PARTITION_DATE"
    type = "DATE"
    as   = "TO_DATE(SPLIT_PART(METADATA$FILENAME, '=', 2), 'YYYY-MM-DD')"
  }

  partition_by = ["PARTITION_DATE"]
}