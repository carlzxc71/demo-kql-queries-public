# Resource group that contains every demo resource. Deleting it tears the whole demo down.
resource "azapi_resource" "rg" {
  type      = "Microsoft.Resources/resourceGroups@2024-03-01"
  parent_id = "/subscriptions/${var.subscription_id}"
  name      = var.resource_group_name
  location  = var.location
  tags      = var.tags
}
