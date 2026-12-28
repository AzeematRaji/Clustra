locals {
  common_tags = {
    project      = "clustra"
    environment  = "shared"
    region       = "canadacentral"
    "managed-by" = "terraform"
    owner        = "azeematraji"
  }
}

resource "azurerm_resource_group" "acr" {
  name     = var.resource_group_name
  location = var.location
  tags     = local.common_tags
}

# One registry for both regions, without geo-replication. Each regional root
# grants AcrPull to its own cluster identity, so no access is granted here.
resource "azurerm_container_registry" "shared" {
  name                = var.registry_name
  resource_group_name = azurerm_resource_group.acr.name
  location            = azurerm_resource_group.acr.location
  sku                 = var.sku
  admin_enabled       = false
  tags                = local.common_tags
}
