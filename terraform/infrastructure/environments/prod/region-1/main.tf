locals {
  common_tags = {
    project      = "clustra"
    environment  = "prod"
    region       = "canadacentral"
    "managed-by" = "terraform"
    owner        = "azeematraji"
  }

  aks_range               = var.subnets["snet-aks"].address_prefixes[0]
  private_endpoints_range = var.subnets["snet-private-endpoints"].address_prefixes[0]

  # Paths and reasons are in docs/networking/network-paths.md. The Front Door
  # rule for snet-aks is added in Phase 5 with the ingress public IP it targets.
  nsg_rules = {
    deny-observability-to-aks = {
      subnet_name                = "snet-aks"
      description                = "The observability VM has a public IP, so it must not be a way into the cluster."
      priority                   = 200
      access                     = "Deny"
      protocol                   = "*"
      source_address_prefix      = var.subnets["snet-observability"].address_prefixes[0]
      destination_address_prefix = "*"
      destination_port_range     = "*"
    }
    allow-documentdb-from-aks = {
      subnet_name                = "snet-private-endpoints"
      description                = "Pods to DocumentDB. They leave the cluster with their node's address."
      priority                   = 100
      access                     = "Allow"
      source_address_prefix      = local.aks_range
      destination_address_prefix = local.private_endpoints_range
      destination_port_range     = "10260"
    }
    allow-https-from-aks = {
      subnet_name                = "snet-private-endpoints"
      description                = "Pods to Key Vault."
      priority                   = 110
      access                     = "Allow"
      source_address_prefix      = local.aks_range
      destination_address_prefix = local.private_endpoints_range
      destination_port_range     = "443"
    }
    deny-all-other-inbound = {
      subnet_name                = "snet-private-endpoints"
      description                = "Overrides the default rule that allows the whole VNet."
      priority                   = 4000
      access                     = "Deny"
      protocol                   = "*"
      source_address_prefix      = "*"
      destination_address_prefix = "*"
      destination_port_range     = "*"
    }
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
  nsg_rules           = local.nsg_rules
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
