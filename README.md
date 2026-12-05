# DevOps & SRE Portfolio — Walid Kriedy

Senior DevOps & SRE Portfolio | Cloud Infrastructure, Kubernetes, Terraform, CI/CD, Automation and Observability.

This repository collects reference implementations from the kind of production platforms I design and run: highly available Kubernetes, infrastructure as code, secure delivery pipelines, observability, and disaster recovery. Each project has its own README covering the architecture, the design decisions and how to use it.

> All hostnames, IPs, bucket names and accounts are placeholders. No client data or credentials are included.

## Projects

| # | Project | Stack | Highlights |
|---|---|---|---|
| 01 | [Kubernetes HA with Rancher & RKE2](01-kubernetes-ha-rancher-rke2) | RKE2, Rancher, HAProxy, keepalived, Longhorn, cert-manager | 3-node etcd quorum, VIP failover, CIS profile, etcd snapshots to S3 |
| 02 | [Terraform AWS Infrastructure](02-terraform-aws) | Terraform, AWS VPC, EKS, RDS, S3, DynamoDB | Reusable modules, remote state with locking, staging/production environments |
| 03 | [GitLab CI/CD Pipelines](03-gitlab-cicd) | GitLab CI, Docker, Trivy, Gitleaks, Helm, Checkov | Lint → test → build → scan → deploy, manual prod gate, atomic rollback |
| 04 | [Docker & Helm](04-docker-helm) | Docker multi-stage, Helm 3 | Non-root hardened image, HPA, PDB, NetworkPolicy, zero-downtime rollouts |
| 05 | [Prometheus & Grafana Monitoring](05-monitoring-prometheus-grafana) | kube-prometheus-stack, Alertmanager, Grafana | SLO burn-rate alerts, golden-signals dashboard, PagerDuty/Slack routing |
| 06 | [Production Troubleshooting](06-production-troubleshooting) | Kubernetes, etcd, Longhorn, CoreDNS, cert-manager | 6 post-mortems: investigation, root cause, fix, prevention |
| 07 | [Backup & Disaster Recovery](07-backup-disaster-recovery) | Velero, etcd snapshots, Longhorn, pg_dump, S3 Object Lock | RTO/RPO targets, 3-2-1 strategy, DR runbook, restore drills |

## Platform overview

```mermaid
flowchart LR
    dev[Developer] -->|git push| gl[GitLab CI/CD]
    gl -->|build + scan| reg[(Container Registry)]
    gl -->|helm upgrade --atomic| k8s
    tf[Terraform] -->|provision| aws[AWS VPC / EKS / RDS]
    subgraph k8s[Kubernetes — RKE2 + Rancher]
      app[Applications] --- lh[(Longhorn)]
      prom[Prometheus] --> graf[Grafana]
      prom --> am[Alertmanager]
      velero[Velero]
    end
    velero --> s3[(S3 — immutable backups)]
    am --> oncall[Slack / PagerDuty]
```

## Core skills

- **Kubernetes:** RKE2, Rancher, EKS, Helm, Longhorn, ingress-nginx, cert-manager, NetworkPolicies, Pod Security
- **Cloud & IaC:** AWS, Terraform (modules, remote state, multi-environment), Ansible
- **CI/CD:** GitLab CI, Docker, container security scanning, GitOps practices
- **Observability:** Prometheus, Grafana, Alertmanager, EFK (Elasticsearch, Fluentd, Kibana), SLOs
- **Reliability:** HA design, incident response, post-mortems, backup and DR, capacity planning
- **Linux & networking:** RHEL/Rocky/Ubuntu, HAProxy, keepalived, DNS, TLS, systemd

## Contact

GitHub: [@WalidKriedy](https://github.com/WalidKriedy)
