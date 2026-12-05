#!/usr/bin/env bash
# Installs ingress-nginx, cert-manager, Longhorn and Rancher on the local cluster.
set -euo pipefail

RANCHER_HOSTNAME="${RANCHER_HOSTNAME:-rancher.example.com}"
ACME_EMAIL="${ACME_EMAIL:?set ACME_EMAIL}"

helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
helm repo add jetstack https://charts.jetstack.io
helm repo add longhorn https://charts.longhorn.io
helm repo add rancher-stable https://releases.rancher.com/server-charts/stable
helm repo update

helm upgrade --install ingress-nginx ingress-nginx/ingress-nginx \
  -n ingress-nginx --create-namespace \
  --set controller.kind=DaemonSet \
  --set controller.hostPort.enabled=true \
  --set controller.config.use-proxy-protocol="true" \
  --set controller.metrics.enabled=true \
  --set controller.metrics.serviceMonitor.enabled=true

helm upgrade --install cert-manager jetstack/cert-manager \
  -n cert-manager --create-namespace \
  --set crds.enabled=true \
  --wait

helm upgrade --install longhorn longhorn/longhorn \
  -n longhorn-system --create-namespace \
  --set defaultSettings.defaultReplicaCount=3 \
  --set defaultSettings.replicaSoftAntiAffinity=false \
  --set defaultSettings.storageMinimalAvailablePercentage=15 \
  --set defaultSettings.backupTarget="s3://example-longhorn-backups@eu-central-1/" \
  --set defaultSettings.backupTargetCredentialSecret=longhorn-s3-credentials \
  --wait

helm upgrade --install rancher rancher-stable/rancher \
  -n cattle-system --create-namespace \
  --set hostname="${RANCHER_HOSTNAME}" \
  --set replicas=3 \
  --set ingress.tls.source=letsEncrypt \
  --set letsEncrypt.email="${ACME_EMAIL}" \
  --set letsEncrypt.ingress.class=nginx \
  --wait

kubectl -n cattle-system rollout status deploy/rancher
echo "Rancher available at https://${RANCHER_HOSTNAME}"
