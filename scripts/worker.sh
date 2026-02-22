#!/bin/bash
set -e
exec > >(tee /var/log/worker-setup.log | logger -t worker-setup) 2>&1
# Unique hostname based on IP last octet
IP_LAST=$$(hostname -I | awk '{print $$1}' | cut -d'.' -f4)
HOSTNAME="k8s-worker-$${IP_LAST}"
echo "Setting hostname to $HOSTNAME"
sudo hostnamectl set-hostname "$HOSTNAME"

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
sudo apt-get update -y || sudo apt-get update -y
sudo apt-get install -y apt-transport-https ca-certificates curl gnupg lsb-release conntrack socat

echo "===== Install containerd ====="
sudo apt-get install -y containerd || { echo "ERROR: containerd failed to install"; exit 1; }
sudo mkdir -p /etc/containerd
containerd config default | sudo tee /etc/containerd/config.toml
sudo sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml
sudo systemctl enable containerd
sudo systemctl restart containerd
[ -S /var/run/containerd/containerd.sock ] || { echo "ERROR: containerd socket missing"; exit 1; }

echo "===== Install Kubernetes packages ====="
sudo mkdir -p /etc/apt/keyrings
curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.31/deb/Release.key \
  | sudo gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.31/deb/ /" \
  | sudo tee /etc/apt/sources.list.d/kubernetes.list

sudo apt-get update -y
sudo apt-get install -y kubelet kubeadm kubectl
sudo apt-mark hold kubelet kubeadm kubectl

echo "===== Enable IP forwarding ====="
echo "net.ipv4.ip_forward=1" | sudo tee -a /etc/sysctl.conf
sudo sysctl -p

echo "===== Reset kubeadm state ====="
sudo kubeadm reset -f || true
sudo rm -rf /etc/cni/net.d /etc/kubernetes

echo "===== Verify containerd ====="
sudo systemctl enable containerd
sudo systemctl restart containerd
[ -S /var/run/containerd/containerd.sock ] || { echo "ERROR: containerd socket missing"; exit 1; }

echo "===== Join cluster ====="
sudo ${JOIN_COMMAND}

echo "===== Worker node setup complete ====="