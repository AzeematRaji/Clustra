
variable "resource_group_name" {
  description = "Name of the resource group hosting networking resources."
  type        = string
}

variable "location" {
  description = "Azure region for networking resources."
  type        = string
}

variable "vnet_name" {
  description = "Name of the virtual network."
  type        = string
}

variable "address_space" {
  description = "Address space assigned to the virtual network."
  type        = list(string)
}

variable "subnets" {
  description = "Subnet configuration driven by the address plan."
  type = map(object({
    address_prefixes                  = list(string)
    nsg_name                          = optional(string)
    private_endpoint_network_policies = optional(string, "Disabled")
  }))
}

variable "nsg_rules" {
  description = "Rules added on top of Azure's defaults, keyed by rule name. Each needs a documented path in docs/networking/network-paths.md."
  type = map(object({
    subnet_name                = string
    description                = string
    priority                   = number
    access                     = string
    direction                  = optional(string, "Inbound")
    protocol                   = optional(string, "Tcp")
    source_address_prefix      = string
    destination_address_prefix = string
    destination_port_range     = string
  }))
  default = {}

  validation {
    condition = alltrue([
      for rule in var.nsg_rules : try(var.subnets[rule.subnet_name].nsg_name, null) != null
    ])
    error_message = "Every rule's subnet_name must be a subnet that has an nsg_name."
  }
}

variable "private_dns_zones" {
  description = "Private DNS zones to create and link to the VNet."
  type = map(object({
    name = string
  }))
  default = {}
}

variable "tags" {
  description = "Common tags applied to supported networking resources."
  type        = map(string)
}
