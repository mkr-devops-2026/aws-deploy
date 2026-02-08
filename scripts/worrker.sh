#!/bin/bash
set -e

LOG=/var/log/k8s-worker.log
exec > >(tee -a $LOG) 2>&1

echo "===== WORKER NODE SETUP START ====="

# Set hostname
hostnamectl set-hostname k8s-worker

# Update hosts file
cat <<EOF >> /etc/hosts
127.0.0.1 localhost
k8s-master
k8s-worker
EOF

# Disable swap
swapoff -a
sed -i '/ swap / s/^/#/g' /etc/fstab

# Kernel modules
cat <<EOF | tee /etc/modules-load.d/k8s.conf
overlay
br_netfilter
EOF

modprobe overlay
modprobe br_netfilter

# Sysctl
cat <<EOF | tee /etc/sysctl.d/k8s.conf
net.bridge.bridge-nf-call-iptables=1
net.bridge.bridge-nf-call-ip6tables=1
net.ipv4.ip_forward=1
EOF

sysctl --system

# Packages
apt-get update -y
apt-get install -y ca-certificates curl gnupg lsb-release apt-transport-https

# Install containerd
mkdir -p /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg

echo "deb [signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" \
| tee /etc/apt/sources.list.d/docker.list

apt-get update -y
apt-get install -y containerd.io

mkdir -p /etc/containerd
containerd config default > /etc/containerd/config.toml
sed -i 's/SystemdCgroup = false/SystemdCgroup = true/g' /etc/containerd/config.toml

systemctl restart containerd
systemctl enable containerd

# Kubernetes packages
curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.31/deb/Release.key | gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg

echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.31/deb/ /" \
| tee /etc/apt/sources.list.d/kubernetes.list

apt-get update -y
apt-get install -y kubelet kubeadm kubectl
apt-mark hold kubelet kubeadm kubectl

systemctl enable kubelet
systemctl start kubelet

# Reset if rerun
kubeadm reset -f || true

# Wait for master join command
sleep 60

if [ -f /joincommand.sh ]; then
  bash /joincommand.sh
else
  echo "Join command not found. Please copy from master."
fi

echo "===== WORKER NODE READY ====="