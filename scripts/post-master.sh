#!/bin/bash
set -e

echo "=== 1. Initializing Kubernetes Control Plane ==="
if [ -f /etc/kubernetes/admin.conf ]; then
  echo "Cluster appears to be already initialized (/etc/kubernetes/admin.conf exists). Skipping kubeadm init."
else
  sudo kubeadm init --pod-network-cidr=192.168.0.0/16
fi

echo "=== 2. Configuring kubectl for current user ==="
mkdir -p "$HOME/.kube"
sudo cp -f /etc/kubernetes/admin.conf "$HOME/.kube/config"
sudo chown "$(id -u)":"$(id -g)" "$HOME/.kube/config"

echo "=== 3. Installing Calico CNI (v3.27.3) ==="
kubectl apply -f https://raw.githubusercontent.com/projectcalico/calico/v3.27.3/manifests/calico.yaml

echo "=== 4. Waiting for Control Plane node to be Ready ==="
kubectl wait --for=condition=Ready node --all --timeout=120s || true
kubectl get nodes

echo ""
echo "=================================================================="
echo "COPY AND RUN THE FOLLOWING COMMAND ON EACH WORKER NODE:"
echo "=================================================================="
echo "sudo $(kubeadm token create --print-join-command)"
echo "=================================================================="
