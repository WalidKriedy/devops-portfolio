#!/usr/bin/env bash
# Restore an RKE2 HA cluster from an etcd snapshot stored in S3.
# Run on the FIRST control-plane node. Other servers are reset and rejoined afterwards.
set -euo pipefail

SNAPSHOT="${1:?usage: etcd-restore.sh <snapshot-name>}"
BUCKET="${ETCD_S3_BUCKET:-example-rke2-etcd-snapshots}"
FOLDER="${ETCD_S3_FOLDER:-prod-cluster}"
REGION="${ETCD_S3_REGION:-eu-central-1}"

echo ">>> 1. List available snapshots"
rke2 etcd-snapshot list --s3 --s3-bucket "$BUCKET" --s3-folder "$FOLDER" --s3-region "$REGION"

read -rp "Restore '${SNAPSHOT}'? This RESETS the cluster. Type 'restore' to continue: " ok
[[ "$ok" == "restore" ]] || { echo "aborted"; exit 1; }

echo ">>> 2. Stop RKE2 on ALL server nodes first (run 'systemctl stop rke2-server' on cp-2, cp-3)"
read -rp "Confirm other servers are stopped [y/N]: " stopped
[[ "$stopped" == "y" ]] || exit 1
systemctl stop rke2-server

echo ">>> 3. Reset cluster from snapshot"
rke2 server \
  --cluster-reset \
  --etcd-s3 \
  --etcd-s3-bucket "$BUCKET" \
  --etcd-s3-folder "$FOLDER" \
  --etcd-s3-region "$REGION" \
  --cluster-reset-restore-path "$SNAPSHOT"

echo ">>> 4. Start RKE2 on this node"
systemctl start rke2-server
export KUBECONFIG=/etc/rancher/rke2/rke2.yaml
until /var/lib/rancher/rke2/bin/kubectl get --raw /readyz >/dev/null 2>&1; do sleep 5; done

cat <<NEXT
>>> 5. On cp-2 and cp-3:
       rm -rf /var/lib/rancher/rke2/server/db
       systemctl start rke2-server
>>> 6. Verify:
       kubectl get nodes
       kubectl get pods -A | grep -v Running
NEXT
