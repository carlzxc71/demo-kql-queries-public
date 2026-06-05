# ===========================================================================
# OPT-IN: Azure Firewall (Basic SKU) for the firewall/ queries (AZFW* tables).
# ===========================================================================
# This entire file is commented out on purpose. The lean default stack does NOT
# deploy a firewall, because:
#   * Even the Basic SKU has a standing hourly cost while it exists (it is the
#     cheapest tier, but not free — check current Azure Firewall pricing first).
#   * The AZFW* tables only return rows once real traffic hits the firewall's
#     rules, so you must generate traffic from behind it to populate the queries.
#
# To opt in:
#   1. Uncomment the two extra subnets in terraform/vm.tf (AzureFirewallSubnet
#      and AzureFirewallManagementSubnet — both names are mandatory for Basic).
#   2. Uncomment everything below.
#   3. `terraform apply`, then route a workload's traffic through the firewall and
#      generate some allowed/denied flows.
#
# Subnet references below assume the vnet's subnets array is, in order:
#   [0] snet-vm  [1] AzureFirewallSubnet  [2] AzureFirewallManagementSubnet
# ---------------------------------------------------------------------------

# resource "azapi_resource" "fw_pip" {
#   type      = "Microsoft.Network/publicIPAddresses@2024-05-01"
#   parent_id = azapi_resource.rg.id
#   name      = "pip-${var.prefix}-fw-data"
#   location  = var.location
#   tags      = var.tags
#   body = {
#     sku        = { name = "Standard" }
#     properties = { publicIPAllocationMethod = "Static" }
#   }
#   schema_validation_enabled = false
# }

# resource "azapi_resource" "fw_mgmt_pip" {
#   type      = "Microsoft.Network/publicIPAddresses@2024-05-01"
#   parent_id = azapi_resource.rg.id
#   name      = "pip-${var.prefix}-fw-mgmt"
#   location  = var.location
#   tags      = var.tags
#   body = {
#     sku        = { name = "Standard" }
#     properties = { publicIPAllocationMethod = "Static" }
#   }
#   schema_validation_enabled = false
# }

# resource "azapi_resource" "fw_policy" {
#   type      = "Microsoft.Network/firewallPolicies@2024-05-01"
#   parent_id = azapi_resource.rg.id
#   name      = "afwp-${var.prefix}"
#   location  = var.location
#   tags      = var.tags
#   body = {
#     properties = {
#       sku             = { tier = "Basic" }
#       threatIntelMode = "Alert" # populates AZFWThreatIntel for matching traffic
#     }
#   }
#   schema_validation_enabled = false
# }

# resource "azapi_resource" "firewall" {
#   type      = "Microsoft.Network/azureFirewalls@2024-05-01"
#   parent_id = azapi_resource.rg.id
#   name      = "afw-${var.prefix}"
#   location  = var.location
#   tags      = var.tags
#   body = {
#     properties = {
#       sku           = { name = "AZFW_VNet", tier = "Basic" }
#       firewallPolicy = { id = azapi_resource.fw_policy.id }
#       ipConfigurations = [
#         {
#           name = "fw-ipconfig"
#           properties = {
#             subnet          = { id = azapi_resource.vnet.output.properties.subnets[1].id }
#             publicIPAddress = { id = azapi_resource.fw_pip.id }
#           }
#         }
#       ]
#       managementIpConfiguration = {
#         name = "fw-mgmt-ipconfig"
#         properties = {
#           subnet          = { id = azapi_resource.vnet.output.properties.subnets[2].id }
#           publicIPAddress = { id = azapi_resource.fw_mgmt_pip.id }
#         }
#       }
#     }
#   }
#   schema_validation_enabled = false
# }

# # Resource-specific diagnostics -> the AZFWNetworkRule / AZFWApplicationRule /
# # AZFWThreatIntel tables. logAnalyticsDestinationType = "Dedicated" is what selects
# # the resource-specific tables instead of the generic AzureDiagnostics table.
# resource "azapi_resource" "fw_to_law" {
#   type      = "Microsoft.Insights/diagnosticSettings@2021-05-01-preview"
#   parent_id = azapi_resource.firewall.id
#   name      = "${var.prefix}-fw-to-law"
#   body = {
#     properties = {
#       workspaceId                 = azapi_resource.law.id
#       logAnalyticsDestinationType = "Dedicated"
#       logs = [
#         { categoryGroup = "allLogs", enabled = true }
#       ]
#     }
#   }
#   schema_validation_enabled = false
# }
