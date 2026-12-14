variable "fortigate_ip_or_fqdn" {
  description = "The IP address or FQDN of the Fortigate device"
  type        = string
}

variable "fortigate_api_token" {
  description = "The API token for the Fortigate device"
  type        = string
  sensitive   = true
}

variable "psksecret" {
  description = "The pre-shared key for the IPsec VPN"
  type        = string
  sensitive   = true
}

variable "user_local_username" {
  description = "The username for the local user on the Fortigate device"
  type        = string
}
variable "user_local_password" {
  description = "The password for the local user on the Fortigate device"
  type        = string
  sensitive   = true
}

variable "user_group_name" {
  description = "The user group for the local user on the Fortigate device"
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
  description = "The name of the IPsec tunnel"
  type        = string
}
