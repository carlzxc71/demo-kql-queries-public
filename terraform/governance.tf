# ---------------------------------------------------------------------------
# Sample resources for the governance/ (Azure Resource Graph) queries. These exist
# purely so the ARG queries return findings out of the box. They are deliberately
# "wrong" — do not copy this NSG rule into anything real.
# ---------------------------------------------------------------------------

# Intentionally-insecure NSG: surfaced by governance/01-nsg-open-to-internet.kql.
resource "azapi_resource" "nsg_open" {
  type      = "Microsoft.Network/networkSecurityGroups@2024-05-01"
  parent_id = azapi_resource.rg.id
  name      = "nsg-${var.prefix}-open-demo"
  location  = var.location
  tags      = var.tags

  body = {
    properties = {
      securityRules = [
        {
          name = "AllowSshRdpFromInternet-DEMO-INSECURE"
          properties = {
            priority                 = 100
            direction                = "Inbound"
            access                   = "Allow"
            protocol                 = "Tcp"
            sourceAddressPrefix      = "0.0.0.0/0"
            sourcePortRange          = "*"
            destinationAddressPrefix = "*"
            destinationPortRanges    = ["22", "3389"]
          }
        }
      ]
    }
  }

  schema_validation_enabled = false
}

# Unattached public IP: surfaced by governance/02-public-ip-exposure.kql.
resource "azapi_resource" "pip_demo" {
  type      = "Microsoft.Network/publicIPAddresses@2024-05-01"
  parent_id = azapi_resource.rg.id
  name      = "pip-${var.prefix}-demo"
  location  = var.location
  tags      = var.tags

  body = {
    sku = { name = "Standard" }
    properties = {
      publicIPAllocationMethod = "Static"
    }
  }

  schema_validation_enabled = false
}

# NOTE: governance/03-missing-required-tags.kql needs no dedicated resource — every
# resource in this stack is tagged with project/owner but not environment/costCenter,
# so they all show up as "missing required tags".
