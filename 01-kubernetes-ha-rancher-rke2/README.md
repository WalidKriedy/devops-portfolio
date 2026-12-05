# Kubernetes HA Architecture — Rancher on RKE2

Production-grade, highly available Kubernetes platform built on **RKE2** (CIS-hardened Kubernetes distribution) and managed with **Rancher**, using **Longhorn** for replicated block storage and **cert-manager** for TLS.

## Architecture

```mermaid
flowchart TB
    users([Users / CI]) --> vip[VIP 10.0.10.100<br/>keepalived]
    vip --> lb1[HAProxy LB-1]
    vip --> lb2[HAProxy LB-2]
    lb1 & lb2 -->|6443 / 9345| cp1[cp-1<br/>etcd + control plane]
    lb1 & lb2 --> cp2[cp-2<br/>etcd + control plane]
    lb1 & lb2 --> cp3[cp-3<br/>etcd + control plane]
    lb1 & lb2 -->|80 / 443| w[Worker pool<br/>ingress-nginx]
    cp1 --- cp2 --- cp3
    w --> lh[(Longhorn<br/>3 replicas)]
    cp1 -. etcd snapshots .-> s3[(S3 bucket)]
```

| Layer | Component | HA strategy |
|---|---|---|
| Entry point | keepalived + HAProxy (2 nodes) | Floating VIP, VRRP failover < 3s |
| Control plane | RKE2 server × 3 | Embedded etcd quorum (tolerates 1 failure) |
| Workloads | RKE2 agent × N | Pod anti-affinity + PodDisruptionBudgets |
| Storage | Longhorn | 3 replicas across nodes, recurring S3 backups |
| Management | Rancher (3 replicas) | Deployed on the local cluster via Helm |
| TLS | cert-manager + Let's Encrypt | Automated issuance and renewal |

## Repository layout

```
config/          RKE2 server/agent configuration (first node, joining nodes, workers)
loadbalancer/    HAProxy + keepalived configuration for the API / ingress VIP
scripts/         Bootstrap scripts: node prep, RKE2 install, Rancher install
manifests/       Post-install manifests (PDBs, Longhorn recurring jobs, StorageClass)
```

## Build order

1. `scripts/prepare-node.sh` on every node (kernel modules, sysctl, swap off, disks for Longhorn).
2. Deploy `loadbalancer/` on the two LB nodes.
3. First server: `config/server-init.yaml` → `scripts/install-rke2.sh server`.
4. Remaining servers: `config/server-join.yaml` → `scripts/install-rke2.sh server`.
5. Workers: `config/agent.yaml` → `scripts/install-rke2.sh agent`.
6. `scripts/install-rancher.sh` → cert-manager, Longhorn and Rancher via Helm.
7. `kubectl apply -f manifests/`.

## Key design decisions

- **Odd number of etcd members (3)** keeps quorum through a single node loss without split-brain.
- **Taint control-plane nodes** (`CriticalAddonsOnly=true:NoExecute`) so application pods never compete with etcd for disk I/O.
- **Dedicated disk for etcd and Longhorn** — etcd is latency-sensitive (fsync p99 < 10ms target).
- **CIS profile enabled** (`profile: cis`) with Pod Security Admission set to `restricted` by default.
- **TLS SANs include the VIP and DNS name** so the API remains reachable through any LB.
- **Automated etcd snapshots to S3** every 6 hours, 28 retained (see [07-backup-disaster-recovery](../07-backup-disaster-recovery)).
