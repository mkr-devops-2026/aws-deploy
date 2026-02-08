module "k8s_cluster" {
  source = "../modules/k8s"
  key_name      = var.key_name
  instance_type = var.instance_type
  master_count  = var.master_count
  worker_count  = var.worker_count
}