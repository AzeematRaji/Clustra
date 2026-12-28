# docker/

Docker Compose configuration for the centralized observability stack running on the Region 1 VM.

## Expected contents

Laid out to mirror the stack, so a component's configuration has exactly one home.

| Path | Purpose |
|---|---|
| `compose.yaml` | Single Compose definition for the whole stack. |
| `nginx/` | Reverse proxy: the only public entry point. TLS termination, authentication and routing to the ingestion backends. |
| `prometheus/` | `prometheus.yml`, recording and alerting rules, scrape targets. |
| `loki/` | Loki configuration and retention settings. |
| `alloy/` | Alloy pipeline configuration, if the VM runs an Alloy agent. |
| `otel-collector/` | OpenTelemetry Collector receiver, processor and exporter configuration. |
| `grafana/` | Provisioned datasources and dashboards, so they are reproducible rather than hand-built. |
| `env.example` | Non-sensitive example of the variables the stack expects. |

## Boundaries

- This directory is configuration, not infrastructure. The VM, disks, network rules, DNS and certificates are Terraform under `terraform/infrastructure/shared/observability/`.
- One collection path per signal. Decide whether Prometheus scrapes targets directly or Alloy collects on its behalf, and do not run both for the same target.
- Ingestion endpoints require TLS and authentication, and are restricted to the approved AKS egress ranges. nginx is the only container that publishes a port publicly; backends and Grafana are reachable only through it or not at all.
- Telemetry delivery must never block application request handling.
- Components are the ones agreed in `PROJECT.md`: Prometheus, Alloy, Loki, Grafana and OpenTelemetry Collector. Tempo is optional and not selected; do not add a trace backend without recording that decision.
- Retention and storage sizing are explicit values, not defaults. The VM's data disks are the limit.
- No secrets in this directory. Credentials arrive through environment files that are not committed, or through the VM's managed identity where the component supports it.

## Who collects what

| Signal | Collected by | Stored in |
|---|---|---|
| Health of the stack's own components | Prometheus scrapes them | Prometheus |
| VM host metrics | Alloy on the VM | Prometheus (remote write) |
| Stack container logs | Alloy on the VM | Loki |
| OTLP metrics and logs from the clusters | OpenTelemetry Collector | Prometheus and Loki |
| Kubernetes metrics and logs | Alloy agents in each cluster (Phase 4) | Prometheus and Loki |

There is no traces pipeline, because no trace backend has been selected. The collector rejects traces.

## Sending telemetry in

nginx accepts only these paths, over HTTPS, with a username and password. Anything else is refused, including Grafana and all queries.

| `POST` to | Goes to | For |
|---|---|---|
| `/v1/metrics`, `/v1/logs` | OpenTelemetry Collector | OTLP over HTTP. gRPC is not exposed. |
| `/loki/api/v1/push` | Loki | Logs from Alloy agents |
| `/api/v1/write` | Prometheus | Metrics from Alloy agents (remote write) |

- **Logins:** one user per region in `htpasswd`. The matching password is kept in that region's Key Vault. To change one, update `htpasswd`; nginx picks it up without a restart.
- **Certificate:** signed by a private CA, which senders must be given so they can verify it. After replacing it, run `docker compose exec nginx nginx -s reload`.
- **Files:** nginx reads `tls.crt`, `tls.key` and `htpasswd` from `NGINX_SECRETS_DIR`. `htpasswd` must be readable by nginx's unprivileged user.
- **If a backend is down,** nginx returns a 5xx error for that path only, and senders are expected to buffer and retry.
- **Grafana** is not reachable through nginx. How people reach it on the VM is decided with #24.

## Run it locally

Needs Docker with about 2 GB of free memory. Costs nothing and touches nothing in Azure.

```bash
cd docker
cp env.example .env        # then set GRAFANA_ADMIN_PASSWORD
./nginx/make-local-secrets.sh
docker compose -f compose.yaml -f compose.local.yaml up -d
```

Grafana is at http://localhost:3000 (user `admin`) with an "Observability stack" dashboard. Prometheus is at http://localhost:9090. The ingestion endpoint is https://localhost:8443, with logins in `nginx/secrets/passwords.txt`. `compose.local.yaml` publishes ports on this machine only; never use it on the VM.

```bash
docker compose down        # add -v to delete the stored data too
```

## Data and retention

- Data lives in named volumes. On the VM, Docker's data directory must be on the data disk (#24), so the volumes survive the VM being rebuilt.
- Metrics are kept for 15 days or 10 GB, whichever comes first, and logs for 14 days. These are provisional until #28. Loki has no size limit, so watch disk use.

## Status

Written and tested locally, not running on a VM yet. Still to come: the VM (#24), the deploy workflow (#27), and where the real certificate and logins come from.
