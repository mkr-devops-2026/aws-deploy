output "master_public_ips" {
  value = module.k8s_cluster.master_public_ips
}

output "worker_public_ips" {
  value = module.k8s_cluster.worker_public_ips
}