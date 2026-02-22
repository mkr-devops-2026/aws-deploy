variable "key_name" {}
variable "master_count" {}
variable "worker_count" {}
variable "private_key_path" {
  description = "Path to private SSH key"
  type        = string
}
