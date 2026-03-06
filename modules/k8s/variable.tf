variable "key_name" {}
variable "master_count" {}
variable "worker_count" {}
variable "private_key" {
  description = "private SSH key"
  type        = string
}
