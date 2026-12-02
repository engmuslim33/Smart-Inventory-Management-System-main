#!/bin/bash
set -e

# 1. ضبط Hostname مميز للـ Master
hostnamectl set-hostname k8s-master

# 2. إعدادات الكيرنل والشبكة لـ Kubernetes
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

# 3. تثبيت Containerd + Kubeadm + Kubelet + Kubectl (v1.30)
apt-get update && apt-get install -y apt-transport-https ca-certificates curl gpg containerd
mkdir -p /etc/containerd
containerd config default | sed 's/SystemdCgroup = false/SystemdCgroup = true/g' | tee /etc/containerd/config.toml
systemctl restart containerd

mkdir -p /etc/apt/keyrings
curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.30/deb/Release.key | gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
echo 'deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.30/deb/ /' | tee /etc/apt/sources.list.d/kubernetes.list
apt-get update && apt-get install -y kubelet kubeadm kubectl
apt-mark hold kubelet kubeadm kubectl

# 4. تهيئة الكلاستر بالتوكن الثابت من Terraform
PRIVATE_IP=$(hostname -I | awk '{print $1}')
kubeadm init \
  --token "${k8s_token}" \
  --token-ttl 0 \
  --apiserver-advertise-address=$PRIVATE_IP \
  --pod-network-cidr=192.168.0.0/16

# 5. ضبط صلاحيات kubectl وتحديد KUBECONFIG صراحةً لضمان عمل Calico أوتوماتيك
mkdir -p /home/ubuntu/.kube /root/.kube
cp -i /etc/kubernetes/admin.conf /home/ubuntu/.kube/config
cp -i /etc/kubernetes/admin.conf /root/.kube/config
chown -R ubuntu:ubuntu /home/ubuntu/.kube
export KUBECONFIG=/etc/kubernetes/admin.conf

# 6. تثبيت شبكة Calico أوتوماتيك
until kubectl get nodes >/dev/null 2>&1; do
  sleep 5
done
kubectl apply -f https://raw.githubusercontent.com/projectcalico/calico/v3.28.0/manifests/calico.yaml
