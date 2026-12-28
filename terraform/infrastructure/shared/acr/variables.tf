variable "subscription_id" {
  description = "ID of the Azure subscription this root deploys into."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-([0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$", var.subscription_id))
    error_message = "subscription_id must be a GUID, for example 00000000-0000-0000-0000-000000000000."
  }
}

variable "resource_group_name" {
  description = "Name of the resource group that holds the registry."
  type        = string
  default     = "rg-clustra-shared-cac-acr"
}

variable "location" {
  description = "Azure region the registry lives in."
  type        = string
  default     = "canadacentral"
}

variable "registry_name" {
  description = "Globally unique registry name. Letters and numbers only."
  type        = string
  default     = "crclustrasharedcac"

  validation {
    condition     = can(regex("^[a-zA-Z0-9]{5,50}$", var.registry_name))
    error_message = "registry_name must be 5 to 50 letters and numbers, with no hyphens."
  }
}

variable "sku" {
  description = "Registry tier. Basic is the cheapest; Standard adds storage and throughput."
  type        = string
  default     = "Basic"

  validation {
    condition     = contains(["Basic", "Standard"], var.sku)
    error_message = "sku must be Basic or Standard. Premium is a separate cost decision."
  }
}
