output "egress_public_ip_name" {
  description = "Name of the AKS egress public IP, looked up by shared/observability."
  value       = azurerm_public_ip.aks_egress.name
}

output "egress_public_ip_address" {
  description = "AKS egress public IP address, allowlisted by the observability VM."
  value       = azurerm_public_ip.aks_egress.ip_address
}
