terraform {
  required_providers {
    fortios = {
      source = "fortinetdev/fortios"
    }
  }
  required_version = ">= 1.0.0"
}

provider "fortios" {
  hostname = var.fortigate_ip_or_fqdn
  token    = var.fortigate_api_token
  insecure = "true"
}

locals {
}

resource "fortios_user_local" "user_local" {
  name   = var.user_local_username
  passwd = var.user_local_password
  type   = "password"
  status = "enable"
}

resource "fortios_user_group" "user_group" {
  name         = var.user_group_name
  group_type   = "firewall"
  max_accounts = 0

  member {
    name = fortios_user_local.user_local.name
  }
}

resource "fortios_firewall_address" "firewall_address" {
  for_each   = var.firewall_addresses
  name       = each.value.name
  subnet     = each.value.cidr
  type       = "ipmask"
  visibility = "enable"
}

resource "fortios_vpnipsec_phase1interface" "vpnipsec_phase1interface" {
  name         = var.ipsec_tunnel_name
  interface    = "port1"
  ike_version  = "2"
  peertype     = "any"
  net_device   = "disable"
  proposal     = "aes128-sha256 aes256-sha256 aes128gcm-prfsha256 aes256gcm-prfsha384 chacha20poly1305-prfsha256"
  dhgrp        = "20 21"
  eap          = "enable"
  eap_identity = "send-request"
  authusrgrp   = fortios_user_group.user_group.name
  nattraversal = "forced"

  psksecret = var.psksecret
  type      = "dynamic"
}

resource "fortios_vpnipsec_phase2interface" "vpnipsec_phase2interface" {
  name       = fortios_vpnipsec_phase1interface.vpnipsec_phase1interface.name
  phase1name = fortios_vpnipsec_phase1interface.vpnipsec_phase1interface.name
  dhgrp      = "20 21"
  proposal   = "aes128-sha256 aes256-sha256 aes128gcm aes256gcm chacha20poly1305"
}


resource "fortios_router_static" "router_static" {
  dst      = fortios_firewall_address.firewall_address["remote_vnet"].subnet
  distance = 5
  device   = fortios_vpnipsec_phase1interface.vpnipsec_phase1interface.name
  priority = 1
  status   = "enable"
}

resource "fortios_firewall_policy" "to_tunnel" {
  name = "port2-to-${var.ipsec_tunnel_name}"

  action     = "accept"
  logtraffic = "utm"
  nat        = "disable"
  status     = "enable"
  schedule   = "always"

  srcintf {
    name = "port2"
  }
  dstintf {

    name = fortios_vpnipsec_phase2interface.vpnipsec_phase2interface.name
  }
  srcaddr {
    name = fortios_firewall_address.firewall_address["local_vnet"].name
  }

  dstaddr {
    name = fortios_firewall_address.firewall_address["remote_vnet"].name
  }

  service {
    name = "ALL"
  }
}

resource "fortios_firewall_policy" "from_tunnel" {
  name = "${var.ipsec_tunnel_name}-to-port2"

  action     = "accept"
  logtraffic = "utm"
  nat        = "disable"
  status     = "enable"
  schedule   = "always"

  srcintf {
    name = fortios_vpnipsec_phase2interface.vpnipsec_phase2interface.name
  }
  dstintf {

    name = "port2"
  }
  srcaddr {
    name = fortios_firewall_address.firewall_address["remote_vnet"].name
  }

  dstaddr {
    name = fortios_firewall_address.firewall_address["local_vnet"].name
  }

  service {
    name = "ALL"
  }
}
