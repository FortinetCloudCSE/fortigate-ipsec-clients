# FortiGate IPsec Clients

Terraform configuration

- Deploys Linux VMs in Azure that act as IPsec point-to-site/dialup FortiGate clients.
- Configures a single FortiGate or Active/Passive FortiGates (ELB/ILB or SDN) to support the clients

Multiple VMs can be deployed, although Azure virtual network size, quotas and VM SKU availability may impose a lower limit.

## What it builds

On FortiGate

- A local FortiGate user and firewall user group for EAP/MSCHAPv2
  authentication.
- Firewall address objects for the local and remote network CIDRs.
- A dynamic IKEv2 IPsec phase 1 interface using the configured PSK, EAP, and
  NAT traversal.
- An IPsec phase 2 interface using the configured tunnel name and proposals.
- A static route to the remote network through the IPsec tunnel.
- Policies allowing traffic from the internal interface (`port2` by default)
  to the tunnel and back, without source NAT.

In Azure

- An Azure resource group and virtual network with one subnet.
- A Standard NAT gateway and public IP for outbound VM traffic.
- One Ubuntu VM for each value in `vm_names`. VMs are named
  `vm01`, `vm02`, and so on. The amount is from `vm_count`.
- A network interface for each VM (no public IP; outbound via the NAT gateway).
- StrongSwan and IPsec configuration on each VM through cloud-init.
- `var.tags` applied to the resource group only.

Each VM initiates a StrongSwan IKEv2 tunnel to the supplied FortiGate public
IP. The FortiGate public IP can be a single FortiGate with attached IP,
an Active/Passive load-balanced frontend IP or direct attached IP to the
primary FortiGate when using SDN failover.

## FortiGate configuration

The [`fortigate`](./fortigate/) directory contains a Terraform
configuration for the FortiGate peer. It uses the FortiOS Terraform provider
to connect to an existing FortiGate and configure the server side of the
IPsec connection. It does not create any Azure resources or FortiGate VMs.

Copy [`fortigate/terraform.tfvars.example`](./fortigate/terraform.tfvars.example)
to `fortigate/terraform.tfvars` and fill in the values. Terraform automatically
loads this file when commands are run from the `fortigate` directory.

| Input | Description |
| --- | --- |
| `fortigate_ip_or_fqdn` | IP address or FQDN of the FortiGate's management API. |
| `fortigate_api_token` | REST API token for a FortiGate API admin. Sensitive. |
| `fortigate_insecure` | Required. Whether to skip TLS certificate verification for the FortiGate API. With `false`, the provider must be able to verify the FortiGate's certificate; a FortiGate still using its default self-signed certificate needs `true`. |
| `psksecret` | IPsec phase 1 pre-shared key. Sensitive. |
| `user_local_username` | Local user the clients authenticate as with EAP-MSCHAPv2. |
| `user_local_password` | Password for that local user. Sensitive. |
| `user_group_name` | Firewall user group containing the local user; used as the phase 1 `authusrgrp`. |
| `ipsec_tunnel_name` | Name of the phase 1 and phase 2 interfaces; also used in the policy names. |
| `local_vnet_cidr` | FortiGate-side subnet the clients reach (address object `local_vnet`). |
| `remote_vnet_cidr` | Remote client network (address object `remote_vnet`). |
| `external_interface` | Optional. Interface the tunnel terminates on. Default `port1`. |
| `internal_interface` | Optional. Interface facing `local_vnet_cidr`. Default `port2`. |

Example:

```hcl
fortigate_ip_or_fqdn = "198.51.100.10"
fortigate_api_token  = "replace-with-api-token"
psksecret            = "replace-with-ipsec-psk"
user_local_username  = "vpn-user"
user_local_password  = "replace-with-user-password"
user_group_name      = "vpn-users"
ipsec_tunnel_name    = "azure-ipsec"
fortigate_insecure   = false

local_vnet_cidr      = "172.16.9.0/24" # FortiGate-side subnet
remote_vnet_cidr     = "10.10.0.0/16"  # Azure client VNet

# Optional; these are the defaults
# external_interface = "port1"
# internal_interface = "port2"
```

### Values that must match across the two stacks

The two configurations are applied separately, so these values must be kept
in sync by hand:

| `azure/point-to-site/terraform.tfvars` | `fortigate/terraform.tfvars` |
| --- | --- |
| `psksecret` | `psksecret` |
| `vnet_cidr` | `remote_vnet_cidr` |
| `remote_subnet` | `local_vnet_cidr` |
| `eap_identity` | `user_local_username` |
| `eap_password` | `user_local_password` |
| `tunnel_id` | `ipsec_tunnel_name` |

## Azure configuration

Copy [`azure/point-to-site/terraform.tfvars.example`](./azure/point-to-site/terraform.tfvars.example)
to `azure/point-to-site/terraform.tfvars` and fill in the values. All inputs
are required. `terraform plan` checks `vnet_cidr` and `subnet_cidr` and
stops with an error if they are malformed or the subnet falls outside the
virtual network.

| Input | Description |
| --- | --- |
| `resource_group_name` | Name of the Azure resource group to create. |
| `location` | Azure region in which to deploy the resources. |
| `vm_count` | Number of Linux client VMs to create. The example creates 2. |
| `vm_size` | Azure VM SKU, such as `Standard_B2s`. |
| `admin_username` | Administrator username configured on every VM. |
| `admin_password` | Administrator password configured on every VM. |
| `vnet_name` | Name of the client virtual network, such as `vnet-client-vm`. |
| `vnet_cidr` | Address space for the client virtual network. Must be a network address (`10.10.0.0/16`, not `10.10.1.0/16`) and /29 or larger. |
| `subnet_name` | Name of the client subnet, such as `snet-client-vm`. |
| `subnet_cidr` | Address range for the client subnet. Must be a network address, /29 or larger, and within `vnet_cidr`. |
| `psksecret` | PSK used by the StrongSwan configuration and the FortiGate tunnel. |
| `fortigate_ip` | Public IP address or addressable host name of the FortiGate peer. |
| `remote_subnet` | FortiGate-side subnet used as the IPsec phase 2 traffic selector. |
| `eap_identity` | EAP identity presented by each Azure VPN client. |
| `eap_password` | EAP-MSCHAPv2 password; must match the FortiGate `user_local_password`. |
| `tunnel_id` | IKE identity the VMs use for the tunnel (local and remote ID, and the PSK's ID). Must match the FortiGate `ipsec_tunnel_name`, which the FortiGate sends as its local ID. |
| `tags` | Azure tags applied to the resource group only. |

Azure credentials are not Terraform variables. The `azurerm` provider reads
them from the environment variables:

- `ARM_SUBSCRIPTION_ID`
- `ARM_TENANT_ID`
- `ARM_CLIENT_ID`
- `ARM_CLIENT_SECRET`

Copy `.env.example` to `.env`, fill in the service principal's values, and
run `source .env` before running Terraform. (Without these variables, the provider falls back to `az login`.)

Keep `terraform.tfvars` and `.env`, especially the password, PSK, and client
secret, out of source control. The repository's `.gitignore` excludes both.

## Prerequisites

- Terraform 1.15 or later.
- An Azure subscription and a service principal with permission to create the
  resource group and networking, public IP, NAT gateway, and VM resources.
- An accessible FortiGate public IP and matching FortiGate IKEv2/IPsec
  configuration for the PSK and traffic selectors.
- Sufficient Azure vCPU quota for `vm_count` VMs of the selected `vm_size`.

## Deploy

Initialize Terraform and review the deployment before applying it.

In each directory run the following Terraform commands. Apply the
FortiGate configuration before the Azure configuration.

```shell
terraform init
terraform plan
terraform apply
```

Destroy the resources when they are no longer needed:

```shell
terraform destroy
```
