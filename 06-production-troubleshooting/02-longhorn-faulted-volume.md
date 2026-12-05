# Case 02 — Longhorn volume faulted after unplanned node reboot

**Severity:** SEV-2 · **Duration:** 45 minutes · **Area:** Storage

## Symptoms
- PostgreSQL StatefulSet pod stuck in `ContainerCreating` after a worker node rebooted.
- Events: `AttachVolume.Attach failed ... volume is not ready for workloads`.
- Longhorn UI: volume state **Faulted**, all replicas `ERR`.

## Investigation
```bash
kubectl -n longhorn-system get volumes.longhorn.io pvc-<id> -o yaml | yq '.status'
kubectl -n longhorn-system get replicas.longhorn.io -l longhornvolume=pvc-<id>
kubectl -n longhorn-system logs -l app=longhorn-manager --since=1h | grep pvc-<id>
```
- Two of three nodes had been drained the same week; the volume had been running on **1 healthy replica** for days because `LonghornVolumeDegraded` was not alerting.
- The node holding the last replica rebooted uncleanly → replica marked failed.

## Resolution
1. Identified the replica with the latest `lastHealthyAt` timestamp and verified data on disk (`/var/lib/longhorn/replicas/...`).
2. Salvaged the volume (Longhorn *Salvage* operation) using that replica.
3. Pod attached; PostgreSQL recovered via WAL replay. Data integrity confirmed with application checks.
4. Longhorn rebuilt the two missing replicas on healthy nodes.

## Prevention
- Added `LonghornVolumeDegraded` / `LonghornVolumeFaulted` alerts.
- Changed node maintenance runbook: drain only after `kubectl get volumes.longhorn.io` shows all volumes `healthy`.
- Set `replicaSoftAntiAffinity=false` so replicas never share a node.
- Verified daily Longhorn backups to S3 are restorable (monthly restore test).
