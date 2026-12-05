# Case 01 — etcd slow disk causing API server timeouts

**Severity:** SEV-2 · **Duration:** ~3 hours (intermittent) · **Area:** RKE2 control plane

## Symptoms
- `kubectl` intermittently returned `etcdserver: request timed out` and `context deadline exceeded`.
- GitLab CI deploy jobs failed randomly in `helm upgrade`.
- Rancher UI showed the cluster flapping between *Active* and *Unavailable*.

## Investigation
```bash
# Leader changes — should be near zero
kubectl -n kube-system exec etcd-cp-1 -- etcdctl \
  --cacert /var/lib/rancher/rke2/server/tls/etcd/server-ca.crt \
  --cert /var/lib/rancher/rke2/server/tls/etcd/server-client.crt \
  --key /var/lib/rancher/rke2/server/tls/etcd/server-client.key \
  endpoint status --cluster -w table
```
- Prometheus: `etcd_server_leader_changes_seen_total` increased 40+ times in an hour.
- `histogram_quantile(0.99, rate(etcd_disk_wal_fsync_duration_seconds_bucket[5m]))` was **~400ms** (healthy < 10ms).
- etcd logs: `slow fdatasync took=1.2s`, `apply request took too long`.
- `iostat -x 1` on cp-2 showed 100% utilization on the shared virtual disk — a nightly backup job on the same hypervisor datastore was saturating I/O.

## Root cause
Control-plane VMs shared a thin-provisioned datastore with backup traffic. etcd's synchronous fsync latency exceeded the heartbeat/election timeouts, triggering repeated leader elections and request timeouts.

## Resolution
1. Moved etcd data (`/var/lib/rancher/rke2/server/db`) to a dedicated SSD-backed disk on each control-plane node, one node at a time to keep quorum.
2. Rescheduled the backup job and applied I/O limits on the hypervisor.
3. Defragmented etcd and verified DB size: `etcdctl defrag --cluster`.

## Prevention
- Added `EtcdHighFsyncLatency` alert (p99 > 50ms for 10m) — see [05-monitoring](../05-monitoring-prometheus-grafana/alerts/node-alerts.yaml).
- Documented the storage requirement in the cluster build standard: dedicated low-latency disk for etcd.
