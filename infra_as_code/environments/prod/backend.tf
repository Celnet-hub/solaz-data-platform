terraform {
  backend "s3" {
    bucket       = "solaz-tfstate-bucket"
    key          = "production/solaz_data_platform/terraform.tfstate"
    region       = "eu-central-1"
    encrypt      = true
    use_lockfile = true
  }
}
