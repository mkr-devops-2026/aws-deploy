#!/bin/bash
set -e

echo "===== Setting hostname ====="
sudo hostnamectl set-hostname k8s-master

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

echo "===== Reset old cluster if exists ====="
sudo kubeadm reset -f || true
sudo rm -rf /etc/kubernetes /var/lib/etcd ~/.kube

echo "===== Initialize cluster ====="
sudo kubeadm init --pod-network-cidr=10.244.0.0/16

#!/bin/bash
set -e

# -------------------------------
# 1. Initialize Kubernetes Master
# -------------------------------
sudo kubeadm init --pod-network-cidr=10.244.0.0/16

# -------------------------------
# 2. Setup kubeconfig for the user
# -------------------------------
mkdir -p $HOME/.kube
sudo cp /etc/kubernetes/admin.conf $HOME/.kube/config
sudo chown $(id -u):$(id -g) $HOME/.kube/config

# Only add KUBECONFIG to .bashrc if not already present
grep -qxF 'export KUBECONFIG=$HOME/.kube/config' ~/.bashrc || \
    echo 'export KUBECONFIG=$HOME/.kube/config' >> ~/.bashrc

# Apply for current session
export KUBECONFIG=$HOME/.kube/config
echo $KUBECONFIG 
# -------------------------------
# 3. Wait for API server to be ready
# -------------------------------
echo "Waiting for Kubernetes API server to become ready..."
until kubectl get nodes &>/dev/null; do
    sleep 5
done

# -------------------------------
# 4. Test cluster
# -------------------------------
kubectl cluster-info
kubectl get nodes

# Test kubectl
kubectl get nodes
echo "===== Install Flannel CNI ====="
kubectl apply -f https://raw.githubusercontent.com/flannel-io/flannel/master/Documentation/kube-flannel.yml

echo "===== Wait for control plane ====="
sleep 30

echo "===== Generate join command ====="
kubeadm token create --print-join-command | tee /home/ubuntu/join-command.sh
chmod +x /home/ubuntu/join-command.sh

echo "===== Master setup completed ====="
