# --- FortiGate API connection ---

variable "fortigate_ip_or_fqdn" {
  description = "IP address or FQDN of the FortiGate management API."
  type        = string
}

variable "fortigate_api_token" {
  description = "REST API token for a FortiGate API admin."
  type        = string
  sensitive   = true
}

variable "fortigate_insecure" {
  description = "Skip TLS certificate verification for the FortiGate API."
  type        = bool
}

# --- Shared by both modules ---

variable "psksecret" {
  description = "IPsec pre-shared key, used by the FortiGate phase 1 and the VMs."
  type        = string
  sensitive   = true
}

variable "eap_identity" {
  description = "EAP identity the VMs present; created as the FortiGate local user."
  type        = string
}

variable "eap_password" {
  description = "EAP-MSCHAPv2 password the VMs use; set as the FortiGate local user's password."
  type        = string
  sensitive   = true
}

variable "ipsec_tunnel_name" {
  description = "FortiGate phase 1/phase 2 interface name and local ID; also the VMs' IKE identity."
  type        = string
}

variable "fortigate_subnet_cidr" {
  description = "FortiGate-side subnet the VMs reach through the tunnel (phase 2 remote selector on the VMs)."
  type        = string

  validation {
    condition     = can(cidrhost(var.fortigate_subnet_cidr, 0))
    error_message = "fortigate_subnet_cidr must be a valid CIDR, e.g. 172.16.9.0/24."
  }
}

variable "vnet_cidr" {
  description = "Azure client virtual network address space; also the FortiGate remote_vnet address object."
  type        = string
}

# --- FortiGate only ---

variable "user_group_name" {
  description = "FortiGate firewall user group containing the local user; used as the phase 1 authusrgrp."
  type        = string
}

variable "external_interface" {
  description = "FortiGate interface the IPsec tunnel terminates on."
  type        = string
  default     = "port1"
}

variable "internal_interface" {
  description = "FortiGate interface facing fortigate_subnet_cidr."
  type        = string
  default     = "port2"
}

# --- Azure only ---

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

variable "subnet_name" {
  description = "Name of the subnet."
  type        = string
}

variable "subnet_cidr" {
  description = "CIDR block for the subnet; must be within vnet_cidr."
  type        = string
}

variable "fortigate_peer_address" {
  description = "FortiGate public IP or host name the VMs use as the IPsec peer."
  type        = string
}

variable "tags" {
  description = "Tags to apply to the resource group."
  type        = map(string)
}
