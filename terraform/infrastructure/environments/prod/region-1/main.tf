locals {
  common_tags = {
    project      = "clustra"
    environment  = "prod"
    region       = "canadacentral"
    "managed-by" = "terraform"
    owner        = "azeematraji"
  }
}

# Create the resource group
resource "azurerm_resource_group" "networking" {
  name     = var.resource_group_name
  location = var.location
  tags     = local.common_tags
}

# Deploy the networking module
module "networking" {
  source = "../../../../modules/networking"

  resource_group_name = azurerm_resource_group.networking.name
  location            = var.location
  vnet_name           = var.vnet_name
  address_space       = var.address_space
  subnets             = var.subnets
  private_dns_zones   = var.private_dns_zones

  tags = local.common_tags
}

# Fixed outbound IP for AKS, attached to the cluster's load balancer in Phase 4.
# The observability VM allowlists this address, so replacing it breaks telemetry
# until the allowlist is updated.
resource "azurerm_public_ip" "aks_egress" {
  name                = var.egress_public_ip_name
  resource_group_name = azurerm_resource_group.networking.name
  location            = var.location
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = local.common_tags
}
