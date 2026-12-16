variable "resource_group_name" {
  description = "Name of the resource group."
  type        = string
}

variable "location" {
  description = "Azure region for the resources."
  type        = string
}

variable "vm_count" {
  description = "Number of VMs to create."
  type        = number
}

variable "vm_size" {
  description = "Size of the VMs."
  type        = string
}

variable "admin_username" {
  description = "Admin username for the VMs."
  type        = string
}

variable "admin_password" {
  description = "Admin password for the VMs."
  type        = string
  sensitive   = true
}

variable "vnet_name" {
  description = "Name of the virtual network."
  type        = string
}

variable "vnet_cidr" {
  description = "CIDR block for the virtual network."
  type        = string

  validation {
    condition     = try(cidrhost(var.vnet_cidr, 0) == split("/", var.vnet_cidr)[0], false)
    error_message = "vnet_cidr must be an IPv4 CIDR whose address is the network address, e.g. 10.10.0.0/16."
  }

  validation {
    condition     = try(tonumber(split("/", var.vnet_cidr)[1]) <= 29, false)
    error_message = "vnet_cidr must be /29 or larger; Azure's smallest VNet address space is /29."
  }
}

variable "subnet_name" {
  description = "Name of the subnet."
  type        = string
}

variable "subnet_cidr" {
  description = "CIDR block for the subnet; must be within vnet_cidr."
  type        = string

  validation {
    condition     = try(cidrhost(var.subnet_cidr, 0) == split("/", var.subnet_cidr)[0], false)
    error_message = "subnet_cidr must be an IPv4 CIDR whose address is the network address, e.g. 10.10.1.0/24."
  }

  validation {
    condition     = try(tonumber(split("/", var.subnet_cidr)[1]) <= 29, false)
    error_message = "subnet_cidr must be /29 or larger; Azure reserves 5 addresses in every subnet."
  }

  validation {
    condition = try(
      tonumber(split("/", var.subnet_cidr)[1]) >= tonumber(split("/", var.vnet_cidr)[1]) &&
      cidrhost("${split("/", var.subnet_cidr)[0]}/${split("/", var.vnet_cidr)[1]}", 0) == cidrhost(var.vnet_cidr, 0),
      false
    )
    error_message = "subnet_cidr (${var.subnet_cidr}) must be within vnet_cidr (${var.vnet_cidr})."
  }
}

variable "fortigate_peer_address" {
  description = "FortiGate public IP used as the IPsec peer."
  type        = string
}

variable "psksecret" {
  description = "Pre-shared key for the IPsec connection."
  type        = string
  sensitive   = true
}

variable "remote_subnet" {
  description = "Remote traffic selector (FortiGate-side subnet); must match the FortiGate phase 2 selector."
  type        = string
}

variable "eap_password" {
  description = "EAP-MSCHAPv2 password for the VPN client; must match the FortiGate local user's password."
  type        = string
  sensitive   = true
}

variable "eap_identity" {
  description = "EAP identity for the VPN client."
  type        = string
}

variable "tunnel_id" {
  description = "Identifier for the IPsec tunnel."
  type        = string
}

variable "tags" {
  description = "Tags to apply to the resource group."
  type        = map(string)
}
