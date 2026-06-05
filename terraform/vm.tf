# ---------------------------------------------------------------------------
# Sample Linux VM that emits Heartbeat + Perf data for the vm-health/ queries.
# No public IP: the Azure Monitor Agent only needs outbound connectivity, so the
# VM stays off the internet. Use Bastion or serial console if you need to log in.
# ---------------------------------------------------------------------------

resource "azapi_resource" "vnet" {
  type      = "Microsoft.Network/virtualNetworks@2024-05-01"
  parent_id = azapi_resource.rg.id
  name      = "vnet-${var.prefix}"
  location  = var.location
  tags      = var.tags

  body = {
    properties = {
      addressSpace = { addressPrefixes = ["10.42.0.0/16"] }
      subnets = [
        {
          name = "snet-vm"
          properties = {
            addressPrefix = "10.42.1.0/24"
          }
        },
        # --- Azure Firewall opt-in: uncomment these two subnets together with
        #     terraform/firewall.tf. Both names are mandatory and fixed.
        # {
        #   name       = "AzureFirewallSubnet"
        #   properties = { addressPrefix = "10.42.2.0/26" }
        # },
        # {
        #   name       = "AzureFirewallManagementSubnet"
        #   properties = { addressPrefix = "10.42.3.0/26" }
        # },
      ]
    }
  }

  response_export_values = ["properties.subnets"]
}

resource "azapi_resource" "nic" {
  type      = "Microsoft.Network/networkInterfaces@2024-05-01"
  parent_id = azapi_resource.rg.id
  name      = "nic-${var.prefix}"
  location  = var.location
  tags      = var.tags

  body = {
    properties = {
      ipConfigurations = [
        {
          name = "ipconfig1"
          properties = {
            subnet                    = { id = azapi_resource.vnet.output.properties.subnets[0].id }
            privateIPAllocationMethod = "Dynamic"
          }
        }
      ]
    }
  }
}

resource "azapi_resource" "vm" {
  type      = "Microsoft.Compute/virtualMachines@2024-07-01"
  parent_id = azapi_resource.rg.id
  name      = "vm-${var.prefix}"
  location  = var.location
  tags      = var.tags

  body = {
    properties = {
      hardwareProfile = { vmSize = var.vm_size }
      storageProfile = {
        imageReference = {
          publisher = "Canonical"
          offer     = "0001-com-ubuntu-server-jammy"
          sku       = "22_04-lts-gen2"
          version   = "latest"
        }
        osDisk = {
          createOption = "FromImage"
          managedDisk  = { storageAccountType = "Standard_LRS" }
        }
      }
      osProfile = {
        computerName  = "vm-${var.prefix}"
        adminUsername = var.admin_username
        linuxConfiguration = {
          disablePasswordAuthentication = true
          ssh = {
            publicKeys = [
              {
                path    = "/home/${var.admin_username}/.ssh/authorized_keys"
                keyData = var.admin_ssh_public_key
              }
            ]
          }
        }
      }
      networkProfile = {
        networkInterfaces = [
          { id = azapi_resource.nic.id }
        ]
      }
    }
  }

  schema_validation_enabled = false
}

# Azure Monitor Agent — collects the data described by the DCR below.
resource "azapi_resource" "ama" {
  type      = "Microsoft.Compute/virtualMachines/extensions@2024-07-01"
  parent_id = azapi_resource.vm.id
  name      = "AzureMonitorLinuxAgent"
  location  = var.location

  body = {
    properties = {
      publisher               = "Microsoft.Azure.Monitor"
      type                    = "AzureMonitorLinuxAgent"
      typeHandlerVersion      = "1.0"
      autoUpgradeMinorVersion = true
      enableAutomaticUpgrade  = true
    }
  }

  schema_validation_enabled = false
}

# Data Collection Rule: which performance counters to gather and where to send them.
# The counter specifiers below are the Linux/AMA names used by the vm-health queries.
resource "azapi_resource" "dcr" {
  type      = "Microsoft.Insights/dataCollectionRules@2023-03-11"
  parent_id = azapi_resource.rg.id
  name      = "dcr-${var.prefix}-vmhealth"
  location  = var.location
  tags      = var.tags

  body = {
    properties = {
      dataSources = {
        performanceCounters = [
          {
            name                       = "perfCounters"
            streams                    = ["Microsoft-Perf"]
            samplingFrequencyInSeconds = 60
            counterSpecifiers = [
              "\\Processor(*)\\% Processor Time",
              "\\Memory(*)\\% Used Memory",
              "\\Memory(*)\\Available MBytes Memory",
              "\\Logical Disk(*)\\Free Megabytes",
              "\\Logical Disk(*)\\% Free Space",
            ]
          }
        ]
      }
      destinations = {
        logAnalytics = [
          {
            name                = "law-dest"
            workspaceResourceId = azapi_resource.law.id
          }
        ]
      }
      dataFlows = [
        {
          streams      = ["Microsoft-Perf"]
          destinations = ["law-dest"]
        }
      ]
    }
  }

  schema_validation_enabled = false
}

# Associates the DCR with the VM. (Heartbeat flows automatically once AMA is connected.)
resource "azapi_resource" "dcra" {
  type      = "Microsoft.Insights/dataCollectionRuleAssociations@2023-03-11"
  parent_id = azapi_resource.vm.id
  name      = "${var.prefix}-vmhealth-assoc"

  body = {
    properties = {
      dataCollectionRuleId = azapi_resource.dcr.id
    }
  }

  schema_validation_enabled = false
}
