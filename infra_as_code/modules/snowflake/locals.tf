locals {
  common_tags = {
    environment = var.env
    terraform   = true
  }

  snowflake_tags = {
    organization = "fncwxve"
    account      = "uu56570"
  }

  raw_tables = toset(["PATIENTS", "PROVIDERS", "CLAIMS", "ENCOUNTERS", "DIAGNOSES"])

  solaz_s3_bucket = "solaz-supplychain-lake"
}

