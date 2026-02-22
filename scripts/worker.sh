#!/bin/bash
set -e

LOG=/var/log/k8s-worker.log
exec > >(tee -a $LOG) 2>&1

echo "===== WORKER NODE SETUP START ====="

MASTER_IP=${MASTER_IP}

hostnamectl set-hostname k8s-worker

swapoff -a
sed -i '/ swap / s/^/#/g' /etc/fstab

cat <<EOF > /etc/modules-load.d/k8s.conf
overlay
br_netfilter
EOF

modprobe overlay
modprobe br_netfilter

cat <<EOF > /etc/sysctl.d/k8s.conf
net.bridge.bridge-nf-call-iptables=1
net.bridge.bridge-nf-call-ip6tables=1
net.ipv4.ip_forward=1
EOF
sysctl --system

apt-get update -y
apt-get install -y ca-certificates curl gnupg lsb-release apt-transport-https socat conntrack iptables

# containerd
mkdir -p /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
echo "deb [signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" > /etc/apt/sources.list.d/docker.list

apt-get update -y
apt-get install -y containerd.io
mkdir -p /etc/containerd
containerd config default > /etc/containerd/config.toml
sed -i 's/SystemdCgroup = false/SystemdCgroup = true/g' /etc/containerd/config.toml
systemctl restart containerd
systemctl enable containerd

# Kubernetes
curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.31/deb/Release.key | gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.31/deb/ /" > /etc/apt/sources.list.d/kubernetes.list

apt-get update -y
apt-get install -y kubelet kubeadm kubectl
apt-mark hold kubelet kubeadm kubectl
systemctl enable kubelet

kubeadm reset -f || true
rm -rf /etc/cni/net.d

echo "Waiting for master join command..."

for i in {1..40}; do
  JOIN_CMD=$(ssh -o StrictHostKeyChecking=no ubuntu@${MASTER_IP} "cat /tmp/joincommand.sh" 2>/dev/null) && break
  sleep 15
done

if [ -z "$JOIN_CMD" ]; then
  echo "Failed to fetch join command"
  exit 1
fi

echo "Joining cluster..."
$JOIN_CMD

echo "===== WORKER NODE READY ====="