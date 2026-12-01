resource "snowflake_database" "solaz_db" {
  name    = var.database_name
  comment = "Solaz Sustainable Apparel ${var.env} analytical database"
}

resource "snowflake_schema" "medallion" {
  for_each = toset(var.medallion_schemas)

  database            = snowflake_database.solaz_db.name
  name                = each.value
  with_managed_access = true
  comment             = "Medallion layer schema: ${each.value}"
}

resource "snowflake_warehouse" "solaz_wh" {
  name              = "SOLAZ_${var.env}_WH"
  warehouse_size    = var.warehouse_size
  auto_suspend      = 60
  max_cluster_count = 1
  min_cluster_count = 1
  auto_resume       = true
  comment           = "Isolated compute warehouse for ${var.env}"
}