# Network paths, DNS and NSG rules

- **Status:** Proposed
- **Date:** 2026-12-28
- **Related:** [Address plan](address-plan.md), [Root dependencies](../terraform/root-dependencies.md), PROJECT.md (Regional networking)

Every connection the platform needs, how names resolve, and the firewall rules that allow it. If a path is not listed here, it should not work.

The rules below are the target. The rules for `snet-aks` and `snet-private-endpoints` are in Terraform, except the Front Door rule, which is added in Phase 5 with the ingress public IP. The VM's rules come with the VM (#24). None are applied yet.

## Paths

Region 1 is Canada Central, Region 2 is East US 2. The VNets are not peered.

| # | From | To | Port | Route | Protected by |
|---|---|---|---|---|---|
| 1 | Users | Front Door | 443 | Internet | Front Door TLS |
| 2 | Front Door | Ingress public IP, each region | 443 | Internet | `AzureFrontDoor.Backend` tag in the NSG, plus the `X-Azure-FDID` check at the ingress |
| 3 | Region 1 pods | DocumentDB primary and replica | 10260 | Private endpoints in the Region 1 VNet | Private endpoint NSG, TLS, database login |
| 4 | Region 2 pods | DocumentDB primary and replica | 10260 | Private endpoints in the Region 2 VNet, then Azure's backbone | Private endpoint NSG, TLS, database login |
| 5 | Pods, each region | That region's Key Vault | 443 | Private endpoint in the same VNet | Private endpoint NSG, Workload Identity |
| 6 | Pods, each region | nginx on the observability VM | 443 | Internet, from the cluster's fixed egress IP | VM NSG allows only the two egress IPs, TLS, login per region |
| 7 | AKS nodes | Shared ACR | 443 | Public endpoint | Managed identity with `AcrPull` |
| 8 | AKS nodes | AKS control plane, Microsoft registries, Entra ID | 443 and others | Internet | Azure's required outbound rules for AKS |
| 9 | Observability VM | Container image registries, OS updates | 443 | Internet | Outbound only |
| 10 | GitHub Actions | Azure Resource Manager | 443 | Internet | OIDC login. No inbound access to any VNet |

Notes:
- **Path 4 is the only cross-region private path.** A private endpoint can target a resource in another region, so no peering is needed.
- **Path 6 is the same for both regions.** Region 1 shares a VNet with the VM but still uses the public endpoint, so there is one configuration to run and test.
- **RabbitMQ has no path here.** It stays inside each cluster.
- **There is no path between the two clusters,** or from the VM into either cluster. Telemetry is always pushed to the VM.

## DNS

| Name | Resolved by | Answers with |
|---|---|---|
| Front Door endpoint | Public DNS | Front Door |
| Ingress origin host name, each region | Public DNS | That region's ingress public IP |
| `*.mongocluster.cosmos.azure.com` | `privatelink.mongocluster.cosmos.azure.com`, one copy per region, linked to that VNet | The private endpoint IPs in the caller's own VNet |
| `*.vault.azure.net` | `privatelink.vaultcore.azure.net`, one copy per region | That region's Key Vault private endpoint |
| Observability ingestion host name | Public DNS | The VM's public IP |
| `*.azurecr.io` | Public DNS | ACR's public endpoint |

- The same zone name exists in both regions on purpose. The copies are separate, so each region gets its own private endpoint addresses.
- The DocumentDB zones are defined in Terraform. The Key Vault zones are not yet; they come with the Key Vaults (#31).
- Pods use the cluster's DNS, which forwards to Azure DNS, so the private zones apply to pods without extra setup.

## NSG rules

Azure's default rules already allow traffic inside the VNet and load balancer health probes, and deny everything else inbound. They allow all outbound. The rules below are only what has to be added.

### `nsg-clustra-prod-<region>-aks` on `snet-aks`

| Priority | Direction | Action | Source | Destination | Port | Why |
|---|---|---|---|---|---|---|
| 100 | Inbound | Allow | `AzureFrontDoor.Backend` | The region's ingress public IP | TCP 443 | Path 2 |
| 200 | Inbound | Deny | `10.10.3.0/27` (Region 1 only) | Any | Any | The VM has a public IP, so it must not be a way into the cluster |

- AKS manages a second NSG on the nodes' network interfaces. Traffic has to pass both, so the ingress Service must also be limited to Front Door with the `service.beta.kubernetes.io/azure-allowed-service-tags` annotation. Never edit the AKS-managed NSG by hand.
- Do not add a broad inbound deny here. Pod-to-pod traffic also passes through this NSG, so a general deny can break the cluster.

### `nsg-clustra-prod-<region>-private-endpoints` on `snet-private-endpoints`

| Priority | Direction | Action | Source | Destination | Port | Why |
|---|---|---|---|---|---|---|
| 100 | Inbound | Allow | `snet-aks` range | `snet-private-endpoints` range | TCP 10260 | Paths 3 and 4 |
| 110 | Inbound | Allow | `snet-aks` range | `snet-private-endpoints` range | TCP 443 | Path 5 |
| 4000 | Inbound | Deny | Any | Any | Any | Overrides the default that allows the whole VNet |

- **These rules only work because the subnet sets `private_endpoint_network_policies = "NetworkSecurityGroupEnabled"`.** Azure ignores NSGs for private endpoints by default, so do not remove it.
- The source is the node subnet, not the pod range, because pods leave the cluster with their node's address.

### `nsg-clustra-prod-<region>-ingress` on `snet-ingress`

No rules. The ingress load balancer is public, so its frontend is a public IP and not an address in this subnet. The subnet stays reserved for a future internal load balancer.

### Observability VM NSG, owned by `shared/observability`

| Priority | Direction | Action | Source | Destination | Port | Why |
|---|---|---|---|---|---|---|
| 100 | Inbound | Allow | Both AKS egress public IPs (`/32` each) | VM | TCP 443 | Path 6 |
| 4000 | Inbound | Deny | Any | Any | Any | Overrides the default that allows the whole VNet |

- SSH is not open. Whatever is chosen for shell access and Grafana (see Open items) needs its own allow rule above the deny.

## How to check it once deployed

- From a pod in each region, the DocumentDB and Key Vault names resolve to `10.10.2.x` or `10.20.2.x`, never a public address.
- A request straight to an ingress public IP from a laptop times out. One through Front Door works.
- A telemetry push from a laptop times out. One from a pod works, and the VM sees the source as that region's egress IP.
- From the VM, connections to the AKS nodes and the private endpoints fail.

Record results in `docs/testing/`.

## Open items

| Item | Needed by |
|---|---|
| **Shell access to the VM.** Bastion's free Developer tier is available in Canada Central and gives a browser SSH session, one at a time. | #24 |
| **How people reach Grafana.** Bastion's free tier cannot tunnel to it. Options: allow our own IPs to reach Grafana through nginx (free, but a reviewed exception to keeping it off the internet), or Bastion Standard with a tunnel (billed hourly). | #24 |
| **How the deploy workflow reaches the VM.** GitHub runners have no fixed IP, so SSH would need a wide-open port. Azure Run Command goes through Resource Manager and needs no inbound rule. | #27 |
| **AKS control plane access.** It has a public address by default, and `AGENTS.md` says not to expose it without a reviewed decision. Options are an IP allowlist or a private cluster. | #30 |
| **Certificate for the ingress.** Front Door needs one from a public CA that matches the origin host name, so each region needs a real DNS name. Self-signed does not work. | #35 |
| **DocumentDB global connection string.** Confirm its host name resolves privately, before and after a promotion. | #41 |
