terraform {
  required_version = ">= 1.5"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.0"
    }
  }
}

variable "resource_group_name" {
  description = "The name of the resource group"
  type        = string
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

locals {
  vm_names = toset([for i in range(var.vm_count) : format("vm%02d", i + 1)])
}

resource "azurerm_resource_group" "resource_group" {
  name     = var.resource_group_name
  location = var.location
  tags     = var.tags
}

resource "azurerm_virtual_network" "virtual_network" {
  resource_group_name = azurerm_resource_group.resource_group.name
  location            = azurerm_resource_group.resource_group.location

  name          = var.vnet_name
  address_space = [var.vnet_cidr]
}

resource "azurerm_subnet" "subnet" {
  resource_group_name = azurerm_resource_group.resource_group.name

  name                 = var.subnet_name
  virtual_network_name = azurerm_virtual_network.virtual_network.name
  address_prefixes     = [var.subnet_cidr]
}

resource "azurerm_public_ip" "public_ip" {
  resource_group_name = azurerm_resource_group.resource_group.name
  location            = azurerm_resource_group.resource_group.location
  tags                = var.tags

  name              = "pip-ng"
  allocation_method = "Static"
  sku               = "Standard"
}

resource "azurerm_nat_gateway" "nat_gateway" {
  resource_group_name = azurerm_resource_group.resource_group.name
  location            = azurerm_resource_group.resource_group.location
  tags                = var.tags

  name     = "ng-client-vm"
  sku_name = "Standard"
}

resource "azurerm_nat_gateway_public_ip_association" "nat_gateway_public_ip_association" {
  nat_gateway_id       = azurerm_nat_gateway.nat_gateway.id
  public_ip_address_id = azurerm_public_ip.public_ip.id
}

resource "azurerm_subnet_nat_gateway_association" "subnet_nat_gateway_association" {
  subnet_id      = azurerm_subnet.subnet.id
  nat_gateway_id = azurerm_nat_gateway.nat_gateway.id
}

resource "azurerm_network_interface" "network_interface" {
  for_each = local.vm_names

  resource_group_name = azurerm_resource_group.resource_group.name
  location            = azurerm_resource_group.resource_group.location
  tags                = var.tags

  name = "nic-${each.key}"

  ip_configuration {
    name                          = "ipconfig1"
    subnet_id                     = azurerm_subnet.subnet.id
    private_ip_address_allocation = "Dynamic"
  }
}

resource "azurerm_linux_virtual_machine" "linux_virtual_machine" {
  for_each = local.vm_names

  resource_group_name = azurerm_resource_group.resource_group.name
  location            = azurerm_resource_group.resource_group.location
  tags                = var.tags

  name                            = "${each.key}"
  size                            = var.vm_size
  admin_username                  = var.admin_username
  admin_password                  = var.admin_password
  disable_password_authentication = false
  network_interface_ids           = [azurerm_network_interface.network_interface[each.key].id]

  custom_data = base64encode(templatefile("${path.module}/cloud-init.yaml", {
    private_ip    = azurerm_network_interface.network_interface[each.key].private_ip_address
    fortigate_ip  = var.fortigate_ip
    psk           = var.psksecret
    remote_subnet = var.remote_subnet
    eap_id        = var.eap_identity
    eap_password  = var.eap_password
  }))

  os_disk {
    caching              = "ReadWrite"
    name                 = "disk-os-${each.key}"
    storage_account_type = "StandardSSD_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }

  boot_diagnostics {
    storage_account_uri = ""
  }
}
