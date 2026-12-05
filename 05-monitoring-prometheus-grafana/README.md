# Monitoring — Prometheus & Grafana

Full observability stack built on **kube-prometheus-stack**: Prometheus (HA pair), Alertmanager (3 replicas), Grafana, node-exporter and kube-state-metrics, with SLO-based alerting routed to Slack and PagerDuty.

## Architecture

```mermaid
flowchart LR
    ne[node-exporter] --> prom
    ksm[kube-state-metrics] --> prom
    sm[ServiceMonitors<br/>apps, ingress, etcd] --> prom
    prom[(Prometheus x2<br/>15d retention)] --> am[Alertmanager x3]
    prom --> graf[Grafana]
    am -->|critical| pd[PagerDuty]
    am -->|warning| slack[Slack]
```

## Contents

| File | Description |
|---|---|
| `values-kube-prometheus-stack.yaml` | Helm values: HA, persistent storage, retention, etcd/controller scraping on RKE2 |
| `alertmanager-config.yaml` | Routing tree, grouping, inhibition rules, receivers |
| `alerts/node-alerts.yaml` | Disk fill prediction, memory pressure, clock skew |
| `alerts/kubernetes-alerts.yaml` | CrashLoopBackOff, OOMKilled, PVC almost full, Longhorn degraded volumes |
| `alerts/slo-alerts.yaml` | Multi-window, multi-burn-rate SLO alerts for API availability (99.9%) |
| `dashboards/api-golden-signals.json` | Grafana dashboard: latency, traffic, errors, saturation |

## Install

```bash
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm upgrade --install kube-prometheus-stack prometheus-community/kube-prometheus-stack \
  -n monitoring --create-namespace -f values-kube-prometheus-stack.yaml
kubectl apply -f alerts/
```

## Alerting philosophy

- **Alert on symptoms, not causes** — page on user-facing SLO burn; causes go to Slack as warnings.
- **Every alert has a runbook URL** and a `severity` label that drives routing.
- **Inhibition** — a `NodeDown` alert suppresses all pod-level alerts on that node to avoid alert storms.
- **`for:` durations** tuned to eliminate flapping without delaying real incidents.
