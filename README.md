# FortiGate IPSEC Clients

Terraform configuration

- Deploys Linux VMs in Azure that act as IPsec point-to-site/dialup FortiGate clients.
- Configures an Single FortiGate or Active/Passive FortiGates (ELB/ILB or SDN) to support the clients 

Multiple VM can be deployed, although Azure virtual network size, quotas and VM SKU availability may impose a lower limit.

## What it builds

On the FortiGate

- A local FortiGate user and firewall user group for EAP/MSCHAPv2
  authentication.
- Firewall address objects for the local and remote network CIDRs.
- A dynamic IKEv2 IPsec phase 1 interface using the configured PSK, EAP, and
  NAT traversal.
- An IPsec phase 2 interface using the configured tunnel name and proposals.
- A static route to the remote network through the IPsec tunnel.
- Policies allowing traffic from `port2` to the tunnel and from the tunnel
  back to `port2`, without source NAT.

In Azure

- An Azure resource group and virtual network with one subnet.
- A network security group that allows SSH, IKE (UDP 500), IPsec NAT-T
  (UDP 4500), ESP, and ICMP.
- A Standard NAT gateway and public IP for outbound VM traffic.
- One Ubuntu VM for each value in `vm_count`. VMs are named
  `vm01-client`, `vm02-client`, and so on.
- A network interface with IP forwarding enabled for each VM.
- StrongSwan and IPsec configuration on each VM through cloud-init.

Each VM initiates a StrongSwan IKEv2 tunnel to the supplied FortiGate public
IP. The FortiGate public IP can be a single fortigate direct attached IP,
amn Active/Passive load-balanced frontend IP or direct attached IP of the
primary FortiGate. The local traffic selector is the VM's private IP address,
and the remote traffic selector is `remote_subnet`. The configuration uses EAP/MSCHAPv2 for
the local side and PSK authentication for the remote FortiGate side.

## FortiGate configuration

The [`fortigate`](./fortigate/) directory contains a separate Terraform
configuration for the FortiGate peer. It uses the FortiOS Terraform provider
to connect to an existing FortiGate and configure the server side of the
IPsec connection. It does not create an Azure resource or a FortiGate VM.

Create `fortigate/terraform.tfvars` with values for the variables declared in
[`fortigate/variables.tf`](./fortigate/variables.tf). Terraform automatically
loads this file when commands are run from the `fortigate` directory:

```hcl
fortigate_ip_or_fqdn = "198.51.100.10"
fortigate_api_token  = "replace-with-api-token"
psksecret            = "replace-with-ipsec-psk"
user_local_username  = "vpn-user"
user_local_password  = "replace-with-user-password"
user_group_name      = "vpn-users"
ipsec_tunnel_name    = "azure-ipsec"

firewall_addresses = {
  local_vnet = {
    name = "local-vnet"
    cidr = "10.0.0.0/16"
  }
  remote_vnet = {
    name = "remote-vnet"
    cidr = "10.1.0.0/16"
  }
}
```

## Azure configuration

The required inputs are defined in `terraform.tfvars.example`:

| Input | Description |
| --- | --- |
| `rg_name` | Name of the Azure resource group to create. |
| `location` | Azure region in which to deploy the resources. |
| `vm_count` | Number of Linux client VMs to create. The example creates 2. |
| `vm_size` | Azure VM SKU, such as `Standard_B2s`. |
| `admin_username` | Administrator username configured on every VM. |
| `admin_password` | Administrator password configured on every VM. |
| `vnet_cidr` | Address space for the client virtual network. |
| `subnet_cidr` | Address range for the client subnet. |
| `ipsec_psk` | PSK used by the StrongSwan configuration and the FortiGate tunnel. |
| `fortigate_ip` | Public IP address or addressable host name of the FortiGate peer. |
| `remote_subnet` | FortiGate-side subnet used as the IPsec phase 2 traffic selector. |
| `eap_identity` | EAP identity presented by each Azure VPN client. |
| `tags` | Azure tags to apply to resources in the resource group. |
| `azure_subscription_id` | Azure subscription in which to deploy resources. |
| `azure_tenant_id` | Microsoft Entra tenant ID for the service principal. |
| `azure_client_id` | Service principal application (client) ID. |
| `azure_client_secret` | Service principal client secret. |

Keep `terraform.tfvars`, especially the password, PSK, and client secret, out
of source control. The repository's `.gitignore` should exclude it.

The values in `terraform.tfvars` include credentials and secrets. Keep this
file out of source control; it is excluded by the repository's `.gitignore`.

## Prerequisites

- Terraform 1.5 or later.
- An Azure subscription and a service principal with permission to create the
  resource group and networking, public IP, NAT gateway, and VM resources.
- An accessible FortiGate public IP and matching FortiGate IKEv2/IPsec
  configuration for the PSK and traffic selectors.
- Sufficient Azure vCPU quota for `vm_count` VMs of the selected `vm_size`.

## Deploy

Initialize Terraform and review the deployment before applying it:

```shell
terraform init
terraform plan
terraform apply
```

Destroy the resources when they are no longer needed:

```shell
terraform destroy
```
