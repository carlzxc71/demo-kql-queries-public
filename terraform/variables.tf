variable "subscription_id" {
  description = "Target Azure subscription ID. Can also be supplied via ARM_SUBSCRIPTION_ID."
  type        = string
}

variable "location" {
  description = "Azure region for all resources."
  type        = string
  default     = "swedencentral"
}

variable "prefix" {
  description = "Short, lowercase prefix used in resource names."
  type        = string
  default     = "kqldemo"

  validation {
    condition     = can(regex("^[a-z0-9]{2,12}$", var.prefix))
    error_message = "prefix must be 2-12 lowercase alphanumeric characters."
  }
}

variable "resource_group_name" {
  description = "Resource group that holds every demo resource."
  type        = string
  default     = "rg-kqldemo"
}

variable "vm_size" {
  description = "Size of the sample Linux VM that emits Heartbeat/Perf data. B1ms (2 GB) also works."
  type        = string
  default     = "Standard_B2s"
}

variable "admin_username" {
  description = "Admin username for the sample Linux VM."
  type        = string
  default     = "azureuser"
}

variable "admin_ssh_public_key" {
  description = "OpenSSH public key for the VM admin user, e.g. file(\"~/.ssh/id_rsa.pub\")."
  type        = string
}

variable "tags" {
  description = "Tags applied to resources. Note: the governance demo intentionally omits the tags required by governance/03-missing-required-tags.kql (environment, costCenter)."
  type        = map(string)
  default = {
    project = "demo-kql-queries"
    owner   = "demo"
  }
}
