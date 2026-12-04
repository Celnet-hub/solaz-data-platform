resource "snowflake_database" "solaz_db" {
  name                        = var.database_name
  data_retention_time_in_days = var.data_retention_time_in_days
  comment                     = "Solaz Sustainable Apparel ${var.env} analytical database"
}

resource "snowflake_schema" "medallion" {
  for_each = toset(var.medallion_schemas)

  database            = snowflake_database.solaz_db.name
  name                = each.value
  with_managed_access = true
  comment             = "Medallion layer schema: ${each.value}"
}

resource "snowflake_warehouse" "solaz_wh" {
  name                         = "SOLAZ_${var.env}_WH"
  warehouse_size               = var.warehouse_size
  auto_suspend                 = 60
  auto_resume                  = true
  initially_suspended          = true
  min_cluster_count            = 1
  max_cluster_count            = 1
  statement_timeout_in_seconds = var.statement_timeout_in_seconds
  comment                      = "Isolated compute warehouse for ${var.env}"
}
