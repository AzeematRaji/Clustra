variable "subscription_id" {
  description = "ID of the Azure subscription this root deploys into."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-([0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$", var.subscription_id))
    error_message = "subscription_id must be a GUID, for example 00000000-0000-0000-0000-000000000000."
  }
}

variable "resource_group_name" {
  description = "Name of the resource group hosting networking resources."
  type        = string
  default     = "rg-clustra-prod-cac"
}

variable "location" {
  description = "Azure region for networking resources."
  type        = string
  default     = "canadacentral"
}

variable "vnet_name" {
  description = "Name of the virtual network."
  type        = string
  default     = "vnet-clustra-prod-cac"
}

variable "address_space" {
  description = "Address space assigned to the virtual network."
  type        = list(string)
  default = [
    "10.10.0.0/16",
  ]
}

variable "subnets" {
  description = "Subnet configuration driven by the address plan."

  type = map(object({
    address_prefixes                  = list(string)
    nsg_name                          = optional(string)
    private_endpoint_network_policies = optional(string, "Disabled")
  }))

  # Ranges come from docs/networking/address-plan.md. snet-observability has no
  # NSG here because the shared/observability root owns that NSG.
  default = {
    "snet-aks" = {
      address_prefixes = ["10.10.0.0/24"]
      nsg_name         = "nsg-clustra-prod-cac-aks"
    }
    "snet-ingress" = {
      address_prefixes = ["10.10.1.0/26"]
      nsg_name         = "nsg-clustra-prod-cac-ingress"
    }
    "snet-private-endpoints" = {
      address_prefixes = ["10.10.2.0/26"]
      nsg_name         = "nsg-clustra-prod-cac-private-endpoints"

      private_endpoint_network_policies = "NetworkSecurityGroupEnabled"
    }
    "snet-observability" = {
      address_prefixes = ["10.10.3.0/27"]
    }
  }
}

variable "private_dns_zones" {
  description = "Private DNS zones to create and link to the VNet."

  type = map(object({
    name = string
  }))

  # Each region has its own copy of this zone, holding the records for the
  # DocumentDB private endpoints in that region's VNet (Phase 6).
  default = {
    documentdb = {
      name = "privatelink.mongocluster.cosmos.azure.com"
    }
  }
}

variable "egress_public_ip_name" {
  description = "Name of the static public IP that AKS uses for outbound traffic."
  type        = string
  default     = "pip-clustra-prod-cac-egress"
}
