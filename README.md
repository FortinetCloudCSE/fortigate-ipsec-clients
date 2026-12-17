# FortiGate IPsec Clients

Terraform configuration that, in a single apply:

- Configures Active/Passive FortiGates (ELB/ILB or SDN) or Single FortiGate to support Point-to-Site IPsec clients.
- Deploys Linux VMs in Azure that act as IPsec point-to-site/dialup FortiGate clients.

![Client Types](./ipsec-clients.png)

Multiple VMs can be deployed, although Azure virtual network size, quotas and VM SKU availability may impose a lower limit.

## Repository layout

| Path | Purpose |
| --- | --- |
| [`main.tf`](./main.tf) | Root module. Configures the `azurerm` and `fortios` providers and calls both modules. |
| [`variables.tf`](./variables.tf) | Root inputs. Values used by both sides are declared once here. |
| [`terraform.tfvars.example`](./terraform.tfvars.example) | Example inputs; copy to `terraform.tfvars`. |
| [`.env.example`](./.env.example) | Example Azure credentials; copy to `.env`. |
| [`modules/fortigate`](./modules/fortigate/) | Configures the server side of the tunnel on an existing FortiGate. |
| [`modules/azure`](./modules/azure/) | Builds the Azure client network and VMs, including their [cloud-init](./modules/azure/cloud-init.yaml) StrongSwan configuration. |

The root module applies the FortiGate module first (`depends_on`), so the
VMs' first connection attempts find a configured peer. `terraform destroy`
removes them in the reverse order.

## What it builds

On FortiGate

- A local FortiGate user and firewall user group for EAP/MSCHAPv2
  authentication.
- Firewall address objects `local_vnet` (FortiGate-side subnet) and
  `remote_vnet` (Azure client VNet).
- A dynamic IKEv2 IPsec phase 1 interface using the configured PSK, EAP, and
  NAT traversal.
- An IPsec phase 2 interface using the configured tunnel name and proposals.
- Policies allowing traffic from the internal interface (`port2` by default)
  to the tunnel and back, without source NAT.

The FortiGate module does not create a static route; the FortiGate adds a
route for each connected dialup client. It does not create any FortiGate VMs.

In Azure

- An Azure resource group and virtual network with one subnet.
- A Standard NAT gateway and public IP for outbound VM traffic.
- One Ubuntu VM for each value in `local.vm_names`, a set generated from
  `vm_count`. VMs are named `vm01`, `vm02`, and so on.
- A network interface for each VM (no public IP; outbound via the NAT gateway).
- StrongSwan and IPsec configuration on each VM through cloud-init.
- `var.tags` applied to the resource group only.

Each VM initiates a StrongSwan IKEv2 tunnel to `fortigate_peer_address`. That
can be a single FortiGate's public IP, an Active/Passive load-balanced
frontend IP, or the IP attached directly to the primary FortiGate when using
SDN failover.

## Configuration

Copy [`terraform.tfvars.example`](./terraform.tfvars.example) to
`terraform.tfvars` in the repository root and fill in the values. Terraform
automatically loads this file when commands are run from the root directory.
All inputs are required unless marked optional.

### FortiGate API connection

| Input | Description |
| --- | --- |
| `fortigate_ip_or_fqdn` | IP address or FQDN of the FortiGate's management API. Not necessarily the same address as `fortigate_peer_address`. |
| `fortigate_api_token` | REST API token for a FortiGate API admin. Sensitive. |
| `fortigate_insecure` | Whether to skip TLS certificate verification for the FortiGate API. With `false`, the provider must be able to verify the FortiGate's certificate; a FortiGate still using its default self-signed certificate needs `true`. |

### Shared by the FortiGate and the Azure VMs

Each of these is set once and passed to both modules, so the two sides of the
tunnel always agree.

| Input | Description | FortiGate module | Azure module |
| --- | --- | --- | --- |
| `psksecret` | IPsec pre-shared key. Sensitive. | `psksecret` | `psksecret` |
| `eap_identity` | VPN user name. Created as the FortiGate local user; presented by each VM as its EAP identity. | `user_local_username` | `eap_identity` |
| `eap_password` | VPN user's EAP-MSCHAPv2 password. Sensitive. | `user_local_password` | `eap_password` |
| `ipsec_tunnel_name` | Name of the FortiGate phase 1 and phase 2 interfaces, also used in the policy names. The FortiGate sends it as its local ID, and the VMs use it as their IKE identity. | `ipsec_tunnel_name` | `tunnel_id` |
| `fortigate_subnet_cidr` | FortiGate-side subnet the VMs reach through the tunnel (address object `local_vnet`; the VMs' phase 2 remote traffic selector). | `local_vnet_cidr` | `remote_subnet` |
| `vnet_cidr` | Address space for the Azure client virtual network (address object `remote_vnet`). Must be a network address (`10.10.0.0/16`, not `10.10.1.0/16`) and /29 or larger. | `remote_vnet_cidr` | `vnet_cidr` |

### FortiGate only

| Input | Description |
| --- | --- |
| `user_group_name` | Firewall user group containing the local user; used as the phase 1 `authusrgrp`. |
| `external_interface` | Interface the tunnel terminates on. Defaults to `port1`. |
| `internal_interface` | Interface facing `fortigate_subnet_cidr`. Default to `port2`. |

### Azure only

| Input | Description |
| --- | --- |
| `resource_group_name` | Name of the Azure resource group to create. |
| `location` | Azure region in which to deploy the resources. |
| `vm_count` | Number of Linux client VMs to create. The example creates 2. |
| `vm_size` | Azure VM SKU, such as `Standard_B2s`. |
| `admin_username` | Administrator username configured on every VM. |
| `admin_password` | Administrator password configured on every VM. Sensitive. |
| `vnet_name` | Name of the client virtual network, such as `vnet-client-vm`. |
| `subnet_name` | Name of the client subnet, such as `snet-client-vm`. |
| `subnet_cidr` | Address range for the client subnet. Must be a network address, /29 or larger, and within `vnet_cidr`. |
| `fortigate_peer_address` | Public IP address or host name of the FortiGate the VMs connect to. |
| `tags` | Azure tags applied to the resource group only. |

`terraform plan` checks `vnet_cidr`, `subnet_cidr` and `fortigate_subnet_cidr`
and stops with an error if they are malformed or the subnet falls outside the
virtual network.

Example `terraform.tfvars`:

```hcl
# FortiGate API connection
fortigate_ip_or_fqdn = "198.51.100.10"
fortigate_api_token  = "replace-with-api-token"
fortigate_insecure   = false

# Shared by the FortiGate and the Azure VMs
psksecret             = "replace-with-ipsec-psk"
eap_identity          = "client"
eap_password          = "replace-with-password"
ipsec_tunnel_name     = "clients"
fortigate_subnet_cidr = "172.16.17.0/24"
vnet_cidr             = "10.10.0.0/16"

# FortiGate only
user_group_name = "vpn-users"
# external_interface = "port1" # Optional; default
# internal_interface = "port2" # Optional; default

# Azure only
resource_group_name    = "rg-ipsec-test"
location               = "eastus2"
vm_count               = 2
vm_size                = "Standard_B2s"
admin_username         = "linuxuser"
admin_password         = "replace-with-password"
vnet_name              = "vnet-client"
subnet_name            = "snet-client"
subnet_cidr            = "10.10.1.0/24"
fortigate_peer_address = "203.0.113.20"

tags = {
  purpose = "fortigate-ipsec-test"
}
```

### Azure credentials

Azure credentials are not Terraform variables. The `azurerm` provider reads
them from the environment variables:

- `ARM_SUBSCRIPTION_ID`
- `ARM_TENANT_ID`
- `ARM_CLIENT_ID`
- `ARM_CLIENT_SECRET`

Copy [`.env.example`](./.env.example) to `.env`, fill in the service
principal's values, and run `source .env` before running Terraform. (Without
these variables, the provider falls back to `az login`.)

Keep `terraform.tfvars`, `.env` and the Terraform state out of source control:
they hold the API token, passwords, PSK and client secret. The repository's
`.gitignore` excludes them.

## Prerequisites

- Terraform 1.15 or later.
- An Azure subscription and a service principal with permission to create the
  resource group and networking, public IP, NAT gateway, and VM resources.
- An existing FortiGate reachable from where Terraform runs (for the API) and
  from the internet at `fortigate_peer_address` (for IKE/IPsec), plus a REST
  API admin token.
- Sufficient Azure vCPU quota for `vm_count` VMs of the selected `vm_size`.

## Deploy

From the repository root, initialize Terraform and review the deployment
before applying it. One apply configures the FortiGate and then builds the
Azure VMs.

```shell
source .env
terraform init
terraform plan
terraform apply
```

Destroy the resources when they are no longer needed:

```shell
terraform destroy
```
