# Backup & Disaster Recovery

Layered backup strategy for a Kubernetes platform, with documented RTO/RPO targets and tested restore procedures.

## Strategy

| Layer | Tool | Frequency | Retention | Target | RPO |
|---|---|---|---|---|---|
| Cluster state (etcd) | RKE2 built-in snapshots | Every 6h | 28 snapshots (7 days) | S3 | 6h |
| K8s resources + PVs | Velero + Longhorn CSI snapshots | Daily, hourly for critical namespaces | 30 days | S3 (separate account) | 1h–24h |
| Block storage | Longhorn recurring backups | Daily | 14 | S3 | 24h |
| PostgreSQL | `pg_dump` CronJob + WAL archiving | Daily dump, continuous WAL | 30 days | S3 (Object Lock) | ~5 min |
| GitLab | `gitlab-backup create` + config tarball | Daily | 14 days | S3 | 24h |

**Targets:** RTO 4h for full cluster loss · RTO 30 min for a single namespace · RPO ≤ 1h for critical data.

## 3-2-1 rule
- **3** copies: live data, in-cluster snapshot, off-site object storage.
- **2** media: Longhorn volumes and S3.
- **1** off-site and **immutable**: S3 Object Lock (compliance mode) in a separate AWS account, protecting against ransomware and accidental deletion.

## Contents
```
velero/      Velero install values and backup schedules
etcd/        etcd snapshot verification and restore script for RKE2
database/    PostgreSQL backup CronJob with S3 upload and integrity check
DR-RUNBOOK.md  Step-by-step recovery procedures and restore-test checklist
```

## Restore testing
Backups that are not tested are not backups. A monthly restore drill restores a production namespace into an isolated `dr-test` namespace, runs smoke tests, and records the measured RTO.
