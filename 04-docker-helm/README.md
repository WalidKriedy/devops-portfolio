# Docker & Helm Configurations

A hardened container image and a production-ready Helm chart for a Node.js API.

## Docker image

`app/Dockerfile` — multi-stage build:

- **Builder stage** installs dev dependencies and compiles; **runtime stage** contains only production `node_modules` and build output.
- Runs as **non-root** (UID 10001) with a **read-only root filesystem** in Kubernetes.
- `tini` as PID 1 for correct signal handling and zombie reaping → graceful shutdown on `SIGTERM`.
- Final image ~**120 MB** vs ~1 GB for a naive `node:20` build.
- `.dockerignore` keeps secrets, `.git` and local artifacts out of the build context.

`app/docker-compose.yml` — local stack with PostgreSQL and Redis, healthchecks and `depends_on: condition: service_healthy`.

## Helm chart

| Feature | Template |
|---|---|
| Rolling update with zero downtime (`maxUnavailable: 0`) | `deployment.yaml` |
| Liveness / readiness / startup probes | `deployment.yaml` |
| Restricted securityContext (drop ALL caps, seccomp) | `deployment.yaml` |
| Config checksum annotation → pod restart on ConfigMap change | `deployment.yaml` |
| Topology spread across zones and nodes | `deployment.yaml` |
| HPA on CPU and memory | `hpa.yaml` |
| PodDisruptionBudget | `pdb.yaml` |
| Ingress with cert-manager TLS | `ingress.yaml` |
| NetworkPolicy (default deny, allow ingress controller + DB egress) | `networkpolicy.yaml` |
| ServiceMonitor for Prometheus | `servicemonitor.yaml` |

```bash
helm upgrade --install api ./chart -n api --create-namespace -f chart/values-production.yaml --atomic
```
