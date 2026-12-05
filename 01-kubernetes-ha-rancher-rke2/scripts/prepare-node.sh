#!/usr/bin/env bash
# Prepare a RHEL/Rocky 9 node for RKE2 + Longhorn.
set -euo pipefail

LONGHORN_DISK="${LONGHORN_DISK:-/dev/sdb}"

echo "[1/6] Disable swap"
swapoff -a
sed -i '/\sswap\s/s/^/#/' /etc/fstab

echo "[2/6] Kernel modules"
cat >/etc/modules-load.d/k8s.conf <<MOD
overlay
br_netfilter
iscsi_tcp
dm_crypt
MOD
modprobe overlay; modprobe br_netfilter; modprobe iscsi_tcp; modprobe dm_crypt

echo "[3/6] Sysctl tuning"
cat >/etc/sysctl.d/90-k8s.conf <<SYS
net.bridge.bridge-nf-call-iptables  = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward                 = 1
fs.inotify.max_user_watches         = 524288
fs.inotify.max_user_instances       = 8192
vm.max_map_count                    = 262144
SYS
sysctl --system >/dev/null

echo "[4/6] Longhorn prerequisites"
dnf install -y iscsi-initiator-utils nfs-utils cryptsetup device-mapper
systemctl enable --now iscsid

echo "[5/6] Prepare dedicated Longhorn disk (${LONGHORN_DISK})"
if ! blkid "${LONGHORN_DISK}" >/dev/null 2>&1; then
  mkfs.xfs "${LONGHORN_DISK}"
fi
mkdir -p /var/lib/longhorn
grep -q "/var/lib/longhorn" /etc/fstab || \
  echo "UUID=$(blkid -s UUID -o value "${LONGHORN_DISK}") /var/lib/longhorn xfs defaults,noatime 0 0" >> /etc/fstab
mount -a

echo "[6/6] NetworkManager: ignore CNI interfaces"
cat >/etc/NetworkManager/conf.d/rke2-canal.conf <<NM
[keyfile]
unmanaged-devices=interface-name:cali*;interface-name:flannel*
NM
systemctl reload NetworkManager

echo "Node prepared."
