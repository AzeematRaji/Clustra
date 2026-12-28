# shared/acr

**Root:** deployment root · **State:** own remote backend key (`shared/acr.tfstate`, proposed) · **Initially deployed:** yes (PLAN Phase 3)

The single shared Azure Container Registry that both production clusters pull from.

## Owns

- The ACR, its resource group and its SKU.
- Registry-level settings. The admin user is disabled, so pulls and pushes use Entra ID identities.
- Nothing about clusters or their identities.

## Does not own

- ACR pull role assignments for cluster identities. Each regional root assigns `AcrPull` to the identity it owns.
- Image builds, tags or pushes. Those come from CI.
- Geo-replication. Not enabled initially; adding a replica is a cost and availability decision to revisit explicitly.

## Inputs from other roots

None. This is one of the first roots applied.

## Outputs consumed elsewhere

- `acr_id` and `login_server`, used by each regional root for image pulls.

## Notes

- Cross-region pulls affect pod start and scale-out time, not settled request latency. Measure the Region 2 pull behaviour and record it in `docs/testing/`.
- The SKU is Basic, the cheapest. The trade-off: limited storage and throughput, and no automatic cleanup of untagged images or private endpoints, which need Premium. The registry endpoint is public but requires authentication. Moving to Standard is an in-place change.
- Destroying this root breaks both clusters' ability to start new pods. Treat it as a production-affecting action.

## Status

Written, not applied yet. The registry is billed from creation, so apply it when images are first needed.
