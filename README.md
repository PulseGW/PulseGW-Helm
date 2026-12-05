# PulseGW Helm

Helm charts for [PulseGW](https://github.com/keremzytn/PulseGW).

## Chart

| Chart | Path | Description |
|-------|------|-------------|
| `pulsegw` | [`charts/pulsegw`](charts/pulsegw) | Gateway Deployment, Services, ConfigMap, optional Ingress/HPA |

## Prerequisites

- Kubernetes 1.25+
- Helm 3.12+
- A PulseGW container image (build via [PulseGW-Docker](https://github.com/keremzytn/PulseGW-Docker))

```bash
# from PulseGW-Docker (sibling workspace folder)
docker compose build pulsegw
# tag/push to your registry, then set image.repository / image.tag
```

## Install

```bash
helm lint charts/pulsegw
helm upgrade --install pulsegw charts/pulsegw \
  --namespace pulsegw --create-namespace \
  --set image.repository=pulsegw \
  --set image.tag=local \
  --set image.pullPolicy=IfNotPresent
```

## Smoke test

```bash
kubectl -n pulsegw port-forward svc/pulsegw 8080:8080 &
kubectl -n pulsegw port-forward svc/pulsegw-admin 9180:9180 &

curl -H "Authorization: Bearer pulsegw-dev-token" http://127.0.0.1:9180/admin/health
```

## Configuration

See [`charts/pulsegw/values.yaml`](charts/pulsegw/values.yaml).

Important knobs:

| Key | Meaning |
|-----|---------|
| `image.*` | Container image |
| `config.gateway` | Full gateway YAML (ConfigMap) |
| `adminToken.value` | Bearer used in probes (keep in sync with YAML token) |
| `service` / `adminService` | Proxy + Admin Services |
| `ingress` / `adminIngress` | Optional Ingress |
| `autoscaling` | Optional HPA |

Default `config.gateway` points upstream `httpbin` at `httpbin.default.svc.cluster.local` — override for your cluster.

## Make targets

```bash
make lint
make template
make package
make install
make uninstall
```

## License

Apache-2.0
