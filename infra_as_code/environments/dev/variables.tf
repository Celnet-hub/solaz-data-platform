variable "snowflake_private_key_path" {
  description = "Path to the Snowflake private key file"
  type        = string
}

variable "aws_account_id" {
  description = "AWS Account ID hosting the S3 RFID telemetry bucket"
  type        = string
}
