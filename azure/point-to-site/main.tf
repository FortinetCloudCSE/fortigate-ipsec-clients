terraform {
  required_version = ">= 1.5"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.0"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = var.azure_subscription_id
  tenant_id       = var.azure_tenant_id
  client_id       = var.azure_client_id
  client_secret   = var.azure_client_secret
}

locals {
  vm_names = {
    for i in range(var.vm_count) :
    format("vm%02s", i + 1) => {
      vm_name = format("vm%02s", i + 1)
    }
  }

  security_rules = {
    # Name, Priority, Direction, Access, Protocol, Source Port, Destination Port, Source Address, Destination Address
    ssh         = ["rule-ssh", 100, "Inbound", "Allow", "Tcp", "*", "22", "*", "*"]
    ike         = ["rule-ike", 110, "Inbound", "Allow", "Udp", "*", "500", "*", "*"]
    ipsec_nat_t = ["rule-ipsec-nat-t", 120, "Inbound", "Allow", "Udp", "*", "4500", "*", "*"]
    esp         = ["rule-esp", 130, "Inbound", "Allow", "Esp", "*", "*", "*", "*"]
    icmp        = ["rule-icmp", 140, "Inbound", "Allow", "Icmp", "*", "*", "*", "*"]
  }
}

resource "azurerm_resource_group" "resource_group" {
  name     = var.rg_name
  location = var.location
  tags     = var.tags
}

resource "azurerm_virtual_network" "virtual_network" {
  resource_group_name = azurerm_resource_group.resource_group.name
  location            = azurerm_resource_group.resource_group.location

  name          = "vnet-client-vm"
  address_space = [var.vnet_cidr]
}

resource "azurerm_subnet" "subnet" {
  resource_group_name = azurerm_resource_group.resource_group.name

  name                 = "snet-client-vm"
  virtual_network_name = azurerm_virtual_network.virtual_network.name
  address_prefixes     = [var.subnet_cidr]
}

resource "azurerm_network_security_group" "network_security_group" {
  resource_group_name = azurerm_resource_group.resource_group.name
  location            = azurerm_resource_group.resource_group.location

  name = "nsg-client"

  dynamic "security_rule" {
    for_each = local.security_rules
    content {
      name                       = security_rule.value[0]
      priority                   = security_rule.value[1]
      direction                  = security_rule.value[2]
      access                     = security_rule.value[3]
      protocol                   = security_rule.value[4]
      source_port_range          = security_rule.value[5]
      destination_port_range     = security_rule.value[6]
      source_address_prefix      = security_rule.value[7]
      destination_address_prefix = security_rule.value[8]
    }
  }
}

resource "azurerm_subnet_network_security_group_association" "subnet_network_security_group_association" {
  subnet_id                 = azurerm_subnet.subnet.id
  network_security_group_id = azurerm_network_security_group.network_security_group.id
}

resource "azurerm_public_ip" "public_ip" {
  resource_group_name = azurerm_resource_group.resource_group.name
  location            = azurerm_resource_group.resource_group.location

  name              = "pip-ng"
  allocation_method = "Static"
  sku               = "Standard"
}

resource "azurerm_nat_gateway" "nat_gateway" {
  resource_group_name = azurerm_resource_group.resource_group.name
  location            = azurerm_resource_group.resource_group.location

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

  name                  = "nic-${each.value.vm_name}"
  ip_forwarding_enabled = true

  ip_configuration {
    name                          = "ipconfig1"
    subnet_id                     = azurerm_subnet.subnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = null
  }
}

resource "azurerm_linux_virtual_machine" "linux_virtual_machine" {
  for_each = local.vm_names

  resource_group_name = azurerm_resource_group.resource_group.name
  location            = azurerm_resource_group.resource_group.location

  name                            = "${each.value.vm_name}-client"
  size                            = var.vm_size
  admin_username                  = var.admin_username
  admin_password                  = var.admin_password
  disable_password_authentication = false
  network_interface_ids           = [azurerm_network_interface.network_interface[each.key].id]

  custom_data = base64encode(templatefile("${path.module}/cloud-init.yaml", {
    private_ip    = azurerm_network_interface.network_interface[each.key].private_ip_address
    fortigate_ip  = var.fortigate_ip
    psk           = var.ipsec_psk
    remote_subnet = var.remote_subnet
    eap_id        = var.eap_identity
  }))

  os_disk {
    caching              = "ReadWrite"
    name                 = "disk-os-${each.value.vm_name}-client"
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
