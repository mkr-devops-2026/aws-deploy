# Kubernetes Cluster Setup using kubeadm on AWS EC2

## Manual Cluster Initialization After EC2 Provisioning
> **Note**
>
> The Kubernetes initialization commands are included in the EC2 user-data script. However, during automated provisioning with Terraform, these commands may execute before the Kubernetes control plane and required services are fully initialized.
>
> As a result, commands such as `kubeadm init`, `kubectl`, and the Calico installation may not complete successfully during instance boot.
>
> Therefore, after all EC2 instances are created and become reachable via SSH, execute the following steps manually to complete the Kubernetes cluster setup.

## Prerequisites

Before proceeding, ensure the following:

- AWS EC2 instances are created successfully.
- Master and worker nodes are reachable through SSH.
- Security Groups allow Kubernetes communication:
  - TCP 6443
  - TCP 2379-2380
  - TCP 10250
  - TCP 10257
  - TCP 10259
  - NodePort range 30000-32767
  - All traffic between cluster nodes
- Containerd is installed and running.
- kubeadm, kubelet, and kubectl are installed.
- 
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
Run These workflows to create required node and cluster configuration

<img width="1916" height="836" alt="image" src="https://github.com/user-attachments/assets/9bd86dc9-0b7c-4c45-8f1b-14020ad02ec2" />
<img width="1907" height="886" alt="image" src="https://github.com/user-attachments/assets/3cb4d574-bd39-4f9e-8e38-1de930d66be3" />
<img width="551" height="82" alt="image" src="https://github.com/user-attachments/assets/ce3c20d7-3cf6-4c58-a919-a95e00856724" />
<img width="1582" height="80" alt="image" src="https://github.com/user-attachments/assets/32fa5896-47d0-4d65-af11-76b8513dc2ba" />

# RUN MANUALLY TO SETUP FULL CLUSTER ON CLI
## Step 1: Initialize the Control Plane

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

## Step 2: Verify the Control Plane

``` bash
kubectl get nodes
```

Example output:

``` text
NAME          STATUS   ROLES           VERSION
ip-10-0-1-4   Ready    control-plane   v1.31.14
```

------------------------------------------------------------------------

## Step 3: Generate the Worker Join Command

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

## Step 4: Join Worker Nodes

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

## Step 5: Verify the Cluster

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

# Cluster Validation

After all worker nodes have joined the cluster, verify the cluster health using the following commands.

## Verify Nodes

```bash
kubectl get nodes
```

Output:

```text
NAME            STATUS   ROLES           AGE   VERSION
ip-10-0-1-4     Ready    control-plane   44m   v1.31.14
ip-10-0-1-134   Ready    <none>          14m   v1.31.14
ip-10-0-1-154   Ready    <none>          14m   v1.31.14
```

**Verification**

- ✅ Control plane is in the `Ready` state.
- ✅ Worker Node 1 is in the `Ready` state.
- ✅ Worker Node 2 is in the `Ready` state.
- ✅ All three nodes have successfully joined the Kubernetes cluster.

---

## Verify System Pods

```bash
kubectl get pods -A
```

Output (abridged):

```text
NAMESPACE     NAME                                       READY   STATUS
kube-system   calico-kube-controllers-798f56bb9d-lw6t6   1/1     Running
kube-system   calico-node-gvbrq                          1/1     Running
kube-system   calico-node-kvjwg                          1/1     Running
kube-system   calico-node-vh772                          1/1     Running
kube-system   coredns-7c65d6cfc9-855fn                   1/1     Running
kube-system   coredns-7c65d6cfc9-p2vqx                   1/1     Running
kube-system   etcd-ip-10-0-1-4                           1/1     Running
kube-system   kube-apiserver-ip-10-0-1-4                 1/1     Running
kube-system   kube-controller-manager-ip-10-0-1-4        1/1     Running
kube-system   kube-proxy-7dc2g                           1/1     Running
kube-system   kube-proxy-89tf7                           1/1     Running
kube-system   kube-proxy-b55bh                           1/1     Running
kube-system   kube-scheduler-ip-10-0-1-4                 1/1     Running
```

### Verification

All critical Kubernetes components are healthy:

| Component | Status |
|-----------|--------|
| kube-apiserver | ✅ Running |
| etcd | ✅ Running |
| kube-controller-manager | ✅ Running |
| kube-scheduler | ✅ Running |
| CoreDNS | ✅ Running |
| kube-proxy | ✅ Running on all nodes |
| Calico Node | ✅ Running on all nodes |
| Calico Controllers | ✅ Running |

---

## Verify Namespaces

```bash
kubectl get namespaces
```

Output:

```text
NAME              STATUS
default           Active
kube-node-lease   Active
kube-public       Active
kube-system       Active
```

### Verification

All default Kubernetes namespaces are active and healthy.

---

## Verify Cluster Information

```bash
kubectl cluster-info
```

Output:

```text
Kubernetes control plane is running at https://10.0.1.4:6443

CoreDNS is running at
https://10.0.1.4:6443/api/v1/namespaces/kube-system/services/kube-dns:dns/proxy
```

### Verification

- Kubernetes API Server is reachable.
- CoreDNS service is operational.
- Control plane is functioning correctly.

---

# Final Cluster Architecture

```text
                     Kubernetes Cluster

                 +--------------------------+
                 |     Control Plane        |
                 |--------------------------|
                 | kube-apiserver           |
                 | etcd                     |
                 | scheduler                |
                 | controller-manager       |
                 +------------+-------------+
                              |
         --------------------------------------------
         |                                          |
+----------------------+                 +----------------------+
|     Worker Node 1    |                 |     Worker Node 2    |
|----------------------|                 |----------------------|
| kubelet              |                 | kubelet              |
| kube-proxy           |                 | kube-proxy           |
| Calico               |                 | Calico               |
+----------------------+                 +----------------------+
```

---

# Cluster Health Summary

| Check | Status |
|--------|--------|
| Kubernetes Control Plane | ✅ Healthy |
| Worker Node 1 | ✅ Ready |
| Worker Node 2 | ✅ Ready |
| Calico Networking | ✅ Installed and Running |
| CoreDNS | ✅ Running |
| kube-proxy | ✅ Running on all nodes |
| API Server | ✅ Reachable |
| etcd | ✅ Healthy |
| Cluster Networking | ✅ Functional |
| Overall Cluster Status | ✅ Production Ready |

---

## Conclusion

The Kubernetes cluster has been successfully provisioned using **kubeadm** on AWS EC2 instances.

The deployment includes:

- One Control Plane node
- Two Worker nodes
- Containerd as the container runtime
- Calico as the CNI plugin
- CoreDNS for service discovery
- Fully operational Kubernetes networking

All nodes are in the **Ready** state, all system pods are **Running**, and the cluster is ready for deploying applications and workloads.
