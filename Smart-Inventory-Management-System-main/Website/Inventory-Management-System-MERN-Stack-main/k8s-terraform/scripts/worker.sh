#!/bin/bash
set -e

PRIVATE_IP=$(hostname -I | awk '{print $1}' | tr '.' '-')
hostnamectl set-hostname "k8s-worker-$PRIVATE_IP"

swapoff -a
sed -i '/ swap / s/^\(.*\)$/#\1/g' /etc/fstab
cat <<EOF | tee /etc/modules-load.d/k8s.conf
overlay
br_netfilter
EOF
modprobe overlay
modprobe br_netfilter

cat <<EOF | tee /etc/sysctl.d/k8s.conf
net.bridge.bridge-nf-call-iptables  = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward                 = 1
EOF
sysctl --system

apt-get update && apt-get install -y apt-transport-https ca-certificates curl gpg containerd netcat-openbsd
mkdir -p /etc/containerd
containerd config default | sed 's/SystemdCgroup = false/SystemdCgroup = true/g' | tee /etc/containerd/config.toml
systemctl restart containerd

mkdir -p /etc/apt/keyrings
curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.30/deb/Release.key | gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
echo 'deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.30/deb/ /' | tee /etc/apt/sources.list.d/kubernetes.list
apt-get update && apt-get install -y kubelet kubeadm kubectl
apt-mark hold kubelet kubeadm kubectl

until nc -z "${master_ip}" 6443; do
  echo "Waiting for Master API Server at ${master_ip}:6443..."
  sleep 10
done

kubeadm join "${master_ip}:6443" \
  --token "${k8s_token}" \
  --discovery-token-unsafe-skip-ca-verification
