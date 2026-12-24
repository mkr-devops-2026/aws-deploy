#!/bin/bash
set -e

if [ -f /etc/kubernetes/kubelet.conf ]; then
  echo "This worker node appears to have already joined a cluster (/etc/kubernetes/kubelet.conf exists)."
  exit 0
fi

# Accept the join command via CLI arguments or interactive prompt
if [ "$#" -gt 0 ]; then
  JOIN_CMD="$*"
else
  echo "Paste the 'kubeadm join ...' command generated from the master node and press [ENTER]:"
  read -r JOIN_CMD
fi

if [[ -z "$JOIN_CMD" ]]; then
  echo "Error: No join command provided."
  exit 1
fi

# Ensure the command runs with sudo if not already included
if [[ "$JOIN_CMD" != sudo* ]]; then
  JOIN_CMD="sudo $JOIN_CMD"
fi

echo "=== Joining Kubernetes Cluster ==="
eval "$JOIN_CMD"

echo "=== Worker node successfully joined! ==="
echo "Run 'kubectl get nodes' on the master node in ~30-60 seconds to verify Ready status."
