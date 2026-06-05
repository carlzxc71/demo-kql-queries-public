output "resource_group_name" {
  description = "Resource group holding the demo. `az group delete -n <this>` tears everything down."
  value       = azapi_resource.rg.name
}

output "workspace_name" {
  description = "Log Analytics workspace name."
  value       = azapi_resource.law.name
}

output "workspace_id" {
  description = "Full ARM resource ID of the workspace."
  value       = azapi_resource.law.id
}

output "workspace_customer_id" {
  description = "Workspace GUID — the scope to select when running Logs queries."
  value       = azapi_resource.law.output.properties.customerId
}
