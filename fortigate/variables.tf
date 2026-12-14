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

variable "psksecret" {
  description = "IPsec phase 1 pre-shared key; must match the Azure psksecret."
  type        = string
  sensitive   = true
}

variable "user_local_username" {
  description = "FortiGate local user the clients authenticate as with EAP-MSCHAPv2; must match the Azure eap_identity."
  type        = string
}

variable "user_local_password" {
  description = "Password for the FortiGate local user; must match the Azure eap_password."
  type        = string
  sensitive   = true
}

variable "user_group_name" {
  description = "FortiGate firewall user group containing the local user; used as the phase 1 authusrgrp."
  type        = string
}

variable "local_vnet_cidr" {
  description = "FortiGate-side subnet the clients reach; must match the Azure remote_subnet."
  type        = string

  validation {
    condition     = can(cidrhost(var.local_vnet_cidr, 0))
    error_message = "local_vnet_cidr must be a valid CIDR, e.g. 172.16.9.0/24."
  }
}

variable "remote_vnet_cidr" {
  description = "Azure client VNet; must match the Azure vnet_cidr."
  type        = string

  validation {
    condition     = can(cidrhost(var.remote_vnet_cidr, 0))
    error_message = "remote_vnet_cidr must be a valid CIDR, e.g. 10.10.0.0/16."
  }
}

variable "external_interface" {
  description = "FortiGate interface the IPsec tunnel terminates on."
  type        = string
  default     = "port1"
}

variable "internal_interface" {
  description = "FortiGate interface facing local_vnet_cidr."
  type        = string
  default     = "port2"
}

variable "ipsec_tunnel_name" {
  description = "Name of the IPsec phase 1 and phase 2 interfaces; also used in the firewall policy names."
  type        = string
}

