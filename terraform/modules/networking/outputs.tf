
output "vnet_id" {
  description = "ID of the virtual network."
  value       = azurerm_virtual_network.vnet.id
}

output "vnet_name" {
  description = "Name of the virtual network."
  value       = azurerm_virtual_network.vnet.name
}

output "subnet_ids" {
  description = "Map of subnet names to subnet IDs."
  value = {
    for name, subnet in azurerm_subnet.subnets :
    name => subnet.id
  }
}

output "nsg_ids" {
  description = "Map of subnet names to NSG IDs."
  value = {
    for name, nsg in azurerm_network_security_group.nsg :
    name => nsg.id
  }
}

output "private_dns_zone_ids" {
  description = "Map of private DNS zone names to IDs."
  value = {
    for name, zone in azurerm_private_dns_zone.zones :
    name => zone.id
  }
}
