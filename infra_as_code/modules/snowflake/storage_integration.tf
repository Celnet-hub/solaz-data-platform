data "aws_caller_identity" "current" {}

# Unified, environment-scoped Snowflake AWS Storage Integration over the existing S3 lake bucket.
# Uses local.aws_iam_role_arn string to avoid a circular dependency with aws_iam_role.snowflake_s3.
resource "snowflake_storage_integration_aws" "solaz_s3_integration" {
  name                 = "SOLAZ_${var.env}_S3_INTEGRATION"
  comment              = "Storage integration for Solaz ${var.env} (Postgres dumps, Google Sheets, RFID telemetry)"
  enabled              = true
  storage_provider     = "S3"
  storage_aws_role_arn = local.aws_iam_role_arn

  storage_allowed_locations = [
    local.postgres_s3_location,
    local.google_sheets_s3_location,
    local.rfid_s3_location,
  ]
}

# Least-privilege AWS IAM Policy scoped strictly to the allowed prefixes in the existing S3 bucket
resource "aws_iam_policy" "snowflake_s3_read" {
  name        = "solaz-${local.env_lower}-snowflake-s3-read"
  description = "Allows Snowflake ${var.env} to read Postgres dumps, Google Sheets dumps, and RFID telemetry from ${var.s3_bucket_name}"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:GetObjectVersion",
        ]
        Resource = [
          "arn:aws:s3:::${var.s3_bucket_name}/${var.postgres_s3_prefix}*",
          "arn:aws:s3:::${var.s3_bucket_name}/${var.google_sheets_s3_prefix}*",
          "arn:aws:s3:::${var.s3_bucket_name}/${var.rfid_s3_prefix}*",
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "s3:ListBucket",
        ]
        Resource = "arn:aws:s3:::${var.s3_bucket_name}"
        Condition = {
          StringLike = {
            "s3:prefix" = [
              "${var.postgres_s3_prefix}*",
              "${var.google_sheets_s3_prefix}*",
              "${var.rfid_s3_prefix}*",
            ]
          }
        }
      },
      {
        Effect   = "Allow"
        Action   = ["s3:GetBucketLocation"]
        Resource = "arn:aws:s3:::${var.s3_bucket_name}"
      },
    ]
  })
}

# AWS IAM Role trusting Snowflake's generated IAM User ARN & External ID for this environment's integration
resource "aws_iam_role" "snowflake_s3" {
  name = local.aws_iam_role_name

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          AWS = snowflake_storage_integration_aws.solaz_s3_integration.describe_output[0].iam_user_arn
        }
        Action = "sts:AssumeRole"
        Condition = {
          StringEquals = {
            "sts:ExternalId" = snowflake_storage_integration_aws.solaz_s3_integration.describe_output[0].external_id
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "snowflake_s3_attach" {
  role       = aws_iam_role.snowflake_s3.name
  policy_arn = aws_iam_policy.snowflake_s3_read.arn
}

# Wait for AWS IAM eventual consistency before Snowflake attempts sts:AssumeRole
resource "time_sleep" "wait_for_iam_propagation" {
  create_duration = "20s"

  depends_on = [
    aws_iam_role.snowflake_s3,
    aws_iam_role_policy_attachment.snowflake_s3_attach,
  ]
}
