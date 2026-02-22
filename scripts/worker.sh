#!/bin/bash
set -e

echo "===== Generate unique hostname ====="
IP_LAST=$$(hostname -I | awk '{print $$1}' | cut -d'.' -f4)
HOSTNAME="k8s-worker-$${IP_LAST}"
sudo hostnamectl set-hostname $HOSTNAME
echo "127.0.0.1 localhost" | sudo tee /etc/hosts
echo "$(hostname -I | awk '{print $1}') $HOSTNAME" | sudo tee -a /etc/hosts

echo "===== Disable swap ====="
sudo swapoff -a
sudo sed -i '/ swap / s/^/#/' /etc/fstab

echo "===== Load kernel modules ====="
cat <<EOF | sudo tee /etc/modules-load.d/k8s.conf
overlay
br_netfilter
EOF

sudo modprobe overlay
sudo modprobe br_netfilter

echo "===== Sysctl config ====="
cat <<EOF | sudo tee /etc/sysctl.d/k8s.conf
net.bridge.bridge-nf-call-iptables  = 1
net.ipv4.ip_forward                 = 1
net.bridge.bridge-nf-call-ip6tables = 1
EOF

sudo sysctl --system

echo "===== Install dependencies ====="
sudo apt-get update -y
sudo apt-get install -y apt-transport-https ca-certificates curl gnupg lsb-release conntrack socat

echo "===== Install containerd ====="
sudo apt-get install -y containerd
sudo mkdir -p /etc/containerd
containerd config default | sudo tee /etc/containerd/config.toml
sudo systemctl restart containerd
sudo systemctl enable containerd

echo "===== Install Kubernetes packages ====="
curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.31/deb/Release.key | sudo gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.31/deb/ /" | sudo tee /etc/apt/sources.list.d/kubernetes.list

sudo apt-get update -y
sudo apt-get install -y kubelet kubeadm kubectl
sudo apt-mark hold kubelet kubeadm kubectl

echo "===== Reset previous cluster data ====="
sudo kubeadm reset -f || true
sudo rm -rf /etc/kubernetes /var/lib/kubelet /etc/cni /var/lib/cni

echo "===== Wait for join command ====="
while [ ! -f /home/ubuntu/join-command.sh ]
do
  echo "Waiting for join-command.sh from master..."
  sleep 10
done

echo "===== Join cluster ====="
sudo bash /home/ubuntu/join-command.sh

echo "===== Worker node setup complete ====="
