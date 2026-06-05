terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azapi = {
      source  = "Azure/azapi"
      version = "2.4.0"
    }
  }
}

# Authentication: Azure CLI (`az login`) by default. The subscription can be set here
# or via the ARM_SUBSCRIPTION_ID environment variable.
provider "azapi" {
  subscription_id = var.subscription_id
}
