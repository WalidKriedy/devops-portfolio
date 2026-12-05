# Disaster Recovery Runbook

## Scenario matrix

| Scenario | Detection | Procedure | Target RTO |
|---|---|---|---|
| Single pod / node failure | Alerts, K8s self-healing | Automatic — verify PDBs held | 0 (automatic) |
| One control-plane node lost | `NodeDown`, etcd member unhealthy | [A. Replace control-plane node](#a-replace-a-control-plane-node) | 1h |
| etcd quorum lost (2 of 3) | API unreachable | [B. Restore etcd from snapshot](#b-restore-etcd-from-snapshot) | 2h |
| Namespace deleted / corrupted | User report, deploy failure | [C. Restore namespace with Velero](#c-restore-a-namespace-with-velero) | 30 min |
| Database corruption / bad migration | App errors, data checks | [D. PostgreSQL point-in-time restore](#d-postgresql-restore) | 1h |
| Full cluster / site loss | Everything down | [E. Rebuild cluster](#e-full-cluster-rebuild) | 4h |

---

## A. Replace a control-plane node
1. Confirm the remaining two members are healthy: `etcdctl endpoint health --cluster`.
2. Remove the dead member: `etcdctl member remove <id>` and `kubectl delete node <node>`.
3. Provision a new VM, run `prepare-node.sh`, place `server-join.yaml`, run `install-rke2.sh server`.
4. Verify 3 healthy members and `kubectl get nodes`.

## B. Restore etcd from snapshot
Run [`etcd/etcd-restore.sh`](etcd/etcd-restore.sh) on cp-1, then rejoin cp-2/cp-3 as printed by the script.
After restore: reconcile any workloads deployed since the snapshot by re-running the latest CI deploy jobs.

## C. Restore a namespace with Velero
```bash
velero backup get --selector velero.io/schedule-name=hourly-critical
velero restore create --from-backup <backup> --include-namespaces app-production --wait
velero restore describe <restore> --details
kubectl -n app-production get pods
```
To restore to a different namespace for inspection: `--namespace-mappings app-production:dr-test`.

## D. PostgreSQL restore
```bash
aws s3 cp s3://example-db-backups/daily/app/app-<ts>.dump .
aws s3 cp s3://example-db-backups/daily/app/app-<ts>.dump.sha256 .
sha256sum -c app-<ts>.dump.sha256
createdb app_restore
pg_restore -d app_restore --no-owner --jobs 4 app-<ts>.dump
# validate row counts / app checks, then switch the application's DATABASE_URL
```

## E. Full cluster rebuild
1. Provision infrastructure (Terraform / VM templates) — see [02-terraform-aws](../02-terraform-aws).
2. Bootstrap RKE2 + Rancher — see [01-kubernetes-ha-rancher-rke2](../01-kubernetes-ha-rancher-rke2).
3. Install Longhorn and Velero pointing to the **same** backup buckets.
4. `velero restore create --from-backup <latest daily-cluster>`.
5. Restore databases (D), then update DNS to the new ingress VIP.
6. Run smoke tests; announce recovery.

---

## Monthly restore drill checklist
- [ ] Restore latest `hourly-critical` backup into `dr-test` namespace
- [ ] Restore latest PostgreSQL dump into a scratch database and validate row counts
- [ ] Restore one Longhorn volume from S3 backup
- [ ] Verify an etcd snapshot is downloadable and passes integrity check
- [ ] Record measured RTO and any issues in the DR log
- [ ] Clean up `dr-test` resources
