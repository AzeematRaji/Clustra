# Partial backend configuration.
# Only this root's state key is fixed here. The storage account details are
# supplied at init time from terraform/backend.hcl, which is not committed:
#
#   terraform init -backend-config="<path to>/terraform/backend.hcl"
terraform {
  backend "azurerm" {
    key = "shared/observability.tfstate"
  }
}
