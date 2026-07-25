# Kubernetes Cluster Setup using `kubeadm` on AWS EC2 Run Manually After Instances creation

## Overview

This guide documents the successful creation of a three-node Kubernetes
cluster using **kubeadm**.

-   Kubernetes Version: **v1.31.14**
-   Container Runtime: **containerd**
-   CNI Plugin: **Calico v3.27.3**
-   Topology:
    -   1 Control Plane (Master)
    -   2 Worker Nodes

------------------------------------------------------------------------
## RUN MANUALLY TO SETUP FULL CLUSTER ON CLI
# Step 1: Initialize the Control Plane

Run the following commands on the **master node**:

``` bash
sudo kubeadm init --pod-network-cidr=192.168.0.0/16

mkdir -p $HOME/.kube
sudo cp /etc/kubernetes/admin.conf $HOME/.kube/config
sudo chown $(id -u):$(id -g) $HOME/.kube/config

kubectl apply -f https://raw.githubusercontent.com/projectcalico/calico/v3.27.3/manifests/calico.yaml
```

> **Note**
>
> If `kubeadm init` is executed again on an already initialized control
> plane, errors such as:
>
> -   Port 6443 is in use
> -   `/etc/kubernetes/manifests/*` already exists
> -   `/var/lib/etcd` is not empty
>
> are expected and simply indicate that the cluster has already been
> initialized.

------------------------------------------------------------------------

# Step 2: Verify the Control Plane

``` bash
kubectl get nodes
```

Example output:

``` text
NAME          STATUS   ROLES           VERSION
ip-10-0-1-4   Ready    control-plane   v1.31.14
```

------------------------------------------------------------------------

# Step 3: Generate the Worker Join Command

On the master node:

``` bash
kubeadm token create --print-join-command
```

Example:

``` bash
kubeadm join 10.0.1.4:6443 \
  --token <token> \
  --discovery-token-ca-cert-hash sha256:<hash>
```

Copy this command and run it on each worker node.

------------------------------------------------------------------------

# Step 4: Join Worker Nodes

Run the generated command on **each worker node**.

Example:

``` bash
sudo kubeadm join 10.0.1.4:6443 \
  --token <token> \
  --discovery-token-ca-cert-hash sha256:<hash>
```

Successful output:

``` text
This node has joined the cluster:

* Certificate signing request was sent to apiserver and a response was received.
* The Kubelet was informed of the new secure connection details.

Run 'kubectl get nodes' on the control-plane to see this node join the cluster.
```

Repeat the same command on every worker node.

------------------------------------------------------------------------

# Step 5: Verify the Cluster

Immediately after joining, worker nodes may appear as **NotReady**.

Example:

``` text
NAME            STATUS     ROLES
ip-10-0-1-134   NotReady   <none>
ip-10-0-1-154   NotReady   <none>
ip-10-0-1-4     Ready      control-plane
```

This is expected while:

-   Calico initializes
-   CNI networking is configured
-   kubelet completes registration

After approximately 30--60 seconds, the nodes should transition to
**Ready**.

Final verification:

``` bash
kubectl get nodes
```

Expected output:

``` text
NAME            STATUS   ROLES           VERSION
ip-10-0-1-4     Ready    control-plane   v1.31.14
ip-10-0-1-134   Ready    <none>          v1.31.14
ip-10-0-1-154   Ready    <none>          v1.31.14
```

------------------------------------------------------------------------

# Validation Commands

``` bash
kubectl get nodes
kubectl get pods -A
kubectl get namespaces
kubectl cluster-info
```

------------------------------------------------------------------------

# Summary

-   Control plane initialized successfully using `kubeadm init`.
-   `kubectl` configured using `admin.conf`.
-   Calico CNI installed.
-   Join command generated with
    `kubeadm token create --print-join-command`.
-   Both worker nodes successfully joined the cluster.
-   Worker nodes briefly entered the `NotReady` state before
    transitioning to `Ready`.
-   The Kubernetes cluster is now fully operational.
