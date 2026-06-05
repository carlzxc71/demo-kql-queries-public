# Subscription-level Activity-log diagnostic setting -> workspace.
# Feeds the AzureActivity table behind every query in the activity/ category.
# `terraform apply` itself writes Administrative events, so these queries return rows
# within minutes (subject to ingestion latency).
resource "azapi_resource" "activity_to_law" {
  type      = "Microsoft.Insights/diagnosticSettings@2021-05-01-preview"
  parent_id = "/subscriptions/${var.subscription_id}"
  name      = "${var.prefix}-activity-to-law"

  body = {
    properties = {
      workspaceId = azapi_resource.law.id
      logs = [
        { category = "Administrative", enabled = true },
        { category = "Security", enabled = true },
        { category = "ServiceHealth", enabled = true },
        { category = "Alert", enabled = true },
        { category = "Recommendation", enabled = true },
        { category = "Policy", enabled = true },
        { category = "Autoscale", enabled = true },
        { category = "ResourceHealth", enabled = true },
      ]
    }
  }

  schema_validation_enabled = false
}
