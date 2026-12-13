variable "fortigate_ip_or_fqdn" {
  description = "The IP address or FQDN of the Fortigate device"
  type        = string
}

variable "fortigate_api_token" {
  description = "The API token for the Fortigate device"
  type        = string
}

variable "psksecret" {
  description = "The pre-shared key for the IPsec VPN"
  type        = string
}

variable "user_local_username" {
  description = "The username for the local user on the Fortigate device"
  type        = string
}
variable "user_local_password" {
  description = "The password for the local user on the Fortigate device"
  type        = string
}

variable "user_group_name" {
  description = "The user group for the local user on the Fortigate device"
  type        = string
}

variable "firewall_addresses" {
  description = "The firewall addresses for the Fortigate device"
  type        = map(object({
    name = string
    cidr = string
  }))
}

variable "ipsec_tunnel_name" {
  description = "The name of the IPsec tunnel"
  type        = string
}
