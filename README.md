# PulseGW Helm

Helm charts for [PulseGW](https://github.com/PulseGW/PulseGW) and [PulseGW-Admin](https://github.com/PulseGW/PulseGW-Admin).

## Charts

| Chart | Path | Description |
|-------|------|-------------|
| `pulsegw` | [`charts/pulsegw`](charts/pulsegw) | Gateway Deployment, proxy/admin Services, ConfigMap, Ingress, HPA |
| `pulsegw-admin` | [`charts/pulsegw-admin`](charts/pulsegw-admin) | Admin UI (nginx SPA) |
| `pulsegw-ingress` | [PulseGW-Ingress](https://github.com/PulseGW/PulseGW-Ingress/tree/main/charts/pulsegw-ingress) | Ingress / Gateway API controller (separate repo) |

## Prerequisites

- Kubernetes 1.25+
- Helm 3.12+
- Images from [PulseGW-Docker](https://github.com/PulseGW/PulseGW-Docker)

```bash
# sibling workspace
cd ../PulseGW-Docker
docker compose -f docker-compose.local.yml build
```

## Install gateway

```bash
helm lint charts/pulsegw
helm upgrade --install pulsegw charts/pulsegw \
  --namespace pulsegw --create-namespace \
  --set image.repository=pulsegw \
  --set image.tag=dev \
  --set image.pullPolicy=IfNotPresent \
  --set adminToken.value="$(openssl rand -hex 32)"
```

## Enterprise demo pack

Overlay: [`charts/pulsegw/values-enterprise.yaml`](charts/pulsegw/values-enterprise.yaml) — Postgres (or file) config persist, in-pod split CP/DP, optional HA lease PVC, migrate Job.

```bash
# Postgres URL required for the default enterprise backend
export POSTGRES_URL="postgres://pulsegw:secret@postgres:5432/pulsegw?sslmode=disable"
export ALLOW_INSECURE_POSTGRES=true   # demo only
make install-enterprise

# Or file-backed lab (no Postgres):
helm upgrade --install pulsegw charts/pulsegw \
  --namespace pulsegw --create-namespace \
  -f charts/pulsegw/values-enterprise.yaml \
  --set image.repository=pulsegw --set image.tag=dev --set image.pullPolicy=IfNotPresent \
  --set adminToken.value="$(openssl rand -hex 32)" \
  --set persist.backend=file --set persist.pvc.enabled=true \
  --set persist.postgresUrl="" --set persist.migrateJob.enabled=false
```

Top-level values (also injectable into the default `config.gateway` via `tpl`):

| Key | Purpose |
|-----|---------|
| `persist.enabled` / `backend` / `postgresUrl` | Durable config versions |
| `persist.pvc.*` | PVC for file persist + HA lease |
| `persist.migrateJob.enabled` | post-install Job → `ensure_schema()` |
| `ha.*` | File-lease leader election |
| `splitProcess.enabled` | Separate control + data containers |

## Install admin UI

Build the admin image with a browser-reachable Admin API URL:

```bash
docker build -f ../PulseGW-Docker/Dockerfile.admin.local \
  --build-context docker=../PulseGW-Docker \
  --build-arg VITE_ADMIN_BASE_URL=http://127.0.0.1:9180 \
  -t pulsegw-admin:dev ../PulseGW-Admin

helm upgrade --install pulsegw-ui charts/pulsegw-admin \
  --namespace pulsegw \
  --set image.repository=pulsegw-admin \
  --set image.tag=dev \
  --set adminApiUrl=http://127.0.0.1:9180
```

> Use release name `pulsegw-ui` so it does not collide with the gateway chart’s `pulsegw-admin` Admin API Service.

## HA control plane (rolling upgrade)

- Keep `podDisruptionBudget.enabled: true` (default chart ships a PDB template) so at least one gateway/CP pod stays ready during drains.
- Enable chart values: `ha.enabled=true` + `persist.pvc.enabled=true` with `accessMode: ReadWriteMany` (lease defaults to `/var/lib/pulsegw/cp.lease` on the PVC).
- Set `ha.allowedAdvertiseUrls` for follower write-forwarding (SSRF allowlist).
- Prefer `replicaCount`/`HPA` changes with PDB `minAvailable: 1` before chaos-killing the leader; expect failover within `leaseTtlSecs`.

## Smoke test

```bash
kubectl -n pulsegw port-forward svc/pulsegw 8080:8080 &
kubectl -n pulsegw port-forward svc/pulsegw-admin 9180:9180 &
kubectl -n pulsegw port-forward svc/pulsegw-ui 8081:80 &

curl -H "Authorization: Bearer $PULSEGW_ADMIN_TOKEN" http://127.0.0.1:9180/admin/health
```

## Configuration

- Gateway: [`charts/pulsegw/values.yaml`](charts/pulsegw/values.yaml)
- Admin UI: [`charts/pulsegw-admin/values.yaml`](charts/pulsegw-admin/values.yaml)

Keep `adminToken.value` / gateway YAML `admin.token` and the UI login token in sync.

### Redis + mTLS

`charts/pulsegw/values.yaml` documents:

- `extraEnv` → `PULSEGW_REDIS_URL` for distributed rate-limit
- `extraVolumes` / `extraVolumeMounts` → mount a Secret for listener `client_ca_file` and upstream client cert/key paths

## Make targets

```bash
make lint
make template
make package
make install
make install-admin
make install-enterprise   # needs POSTGRES_URL
make smoke-k8s            # needs cluster + release; uses admin Secret if token unset
make uninstall
make uninstall-admin
```

## License

Apache-2.0
