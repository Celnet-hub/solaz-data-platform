terraform {
  backend "s3" {
    bucket = "solaz-tfstate-bucket"
    key    = "production/forge/terraform.tfstate"
    region = "eu-central-1"
  }
}
