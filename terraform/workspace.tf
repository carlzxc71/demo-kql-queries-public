# Log Analytics workspace — the single destination for all Logs-based queries
# (cost, activity, and vm-health categories).
resource "azapi_resource" "law" {
  type      = "Microsoft.OperationalInsights/workspaces@2023-09-01"
  parent_id = azapi_resource.rg.id
  name      = "log-${var.prefix}"
  location  = var.location
  tags      = var.tags

  body = {
    properties = {
      sku             = { name = "PerGB2018" }
      retentionInDays = 30
      features = {
        enableLogAccessUsingOnlyResourcePermissions = true
      }
    }
  }

  response_export_values = ["properties.customerId"]
}
