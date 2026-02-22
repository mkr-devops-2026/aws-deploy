module "k8s_cluster" {
  source = "../modules/k8s"
  key_name      = var.key_name
  master_count  = var.master_count
  worker_count  = var.worker_count
  private_key_path = var.private_key_path
}
