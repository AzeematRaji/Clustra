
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
    address_prefixes = list(string)
    nsg_name         = optional(string)
  }))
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
