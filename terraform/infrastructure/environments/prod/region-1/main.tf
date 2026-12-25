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