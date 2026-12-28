output "acr_id" {
  description = "Resource ID of the shared registry, used as the scope for AcrPull."
  value       = azurerm_container_registry.shared.id
}

output "login_server" {
  description = "Registry host name, used in image references."
  value       = azurerm_container_registry.shared.login_server
}
