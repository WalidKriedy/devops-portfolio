#!/usr/bin/env bash
# Usage: install-rke2.sh server|agent [version]
set -euo pipefail

ROLE="${1:?role required: server|agent}"
VERSION="${2:-v1.30.6+rke2r1}"

curl -sfL https://get.rke2.io | INSTALL_RKE2_TYPE="${ROLE}" INSTALL_RKE2_VERSION="${VERSION}" sh -

# CIS profile requires the etcd user
if [[ "${ROLE}" == "server" ]]; then
  id etcd >/dev/null 2>&1 || useradd -r -c "etcd user" -s /sbin/nologin -M etcd -U
  cp -f /usr/local/share/rke2/rke2-cis-sysctl.conf /etc/sysctl.d/60-rke2-cis.conf
  systemctl restart systemd-sysctl
fi

systemctl enable --now "rke2-${ROLE}.service"

if [[ "${ROLE}" == "server" ]]; then
  echo "Waiting for node to become Ready..."
  export KUBECONFIG=/etc/rancher/rke2/rke2.yaml
  until /var/lib/rancher/rke2/bin/kubectl get nodes "$(hostname)" 2>/dev/null | grep -q " Ready"; do
    sleep 10
  done
  /var/lib/rancher/rke2/bin/kubectl get nodes -o wide
fi
