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
}

variable "subnet_name" {
  description = "Name of the subnet."
  type        = string
}

variable "subnet_cidr" {
  description = "CIDR block for the subnet."
  type        = string
}

variable "fortigate_ip" {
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

variable "tags" {
  description = "Tags to apply to all resources."
  type        = map(string)
}
