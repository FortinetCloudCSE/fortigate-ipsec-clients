terraform {
  required_version = ">= 1.15"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.0"
    }
    fortios = {
      source  = "fortinetdev/fortios"
      version = "~> 1.26"
    }
  }
}

# Credentials come from the ARM_SUBSCRIPTION_ID, ARM_TENANT_ID
# ARM_CLIENT_ID and ARM_CLIENT_SECRET environment variables
# (see .env.example).
provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }
}

provider "fortios" {
  hostname = var.fortigate_ip_or_fqdn
  token    = var.fortigate_api_token
  insecure = var.fortigate_insecure
}

# Server side of the tunnel on an existing FortiGate.
module "fortigate" {
  source = "./modules/fortigate"

  psksecret           = var.psksecret
  user_local_username = var.eap_identity
  user_local_password = var.eap_password
  user_group_name     = var.user_group_name
  ipsec_tunnel_name   = var.ipsec_tunnel_name
  local_vnet_cidr     = var.fortigate_subnet_cidr
  remote_vnet_cidr    = var.vnet_cidr
  external_interface  = var.external_interface
  internal_interface  = var.internal_interface
}

# Azure client VMs. Created after the FortiGate is configured so the
# VMs' first connection attempts find a ready peer.
module "azure" {
  source = "./modules/azure"

  depends_on = [module.fortigate]

  resource_group_name    = var.resource_group_name
  location               = var.location
  vm_count               = var.vm_count
  vm_size                = var.vm_size
  admin_username         = var.admin_username
  admin_password         = var.admin_password
  vnet_name              = var.vnet_name
  vnet_cidr              = var.vnet_cidr
  subnet_name            = var.subnet_name
  subnet_cidr            = var.subnet_cidr
  fortigate_peer_address = var.fortigate_peer_address
  psksecret              = var.psksecret
  remote_subnet          = var.fortigate_subnet_cidr
  eap_identity           = var.eap_identity
  eap_password           = var.eap_password
  tunnel_id              = var.ipsec_tunnel_name
  tags                   = var.tags
}
