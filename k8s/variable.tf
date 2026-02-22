variable "region" {
  default = "us-east-1"
}

variable "key_name" {
  description = "EC2 key pair name"
  default = "aws-key1"
}
variable "instance_type" {
  default = "t3.micro"
}

variable "master_count" {
  default = 1
}

variable "worker_count" {
  default = 2
}
variable "private_key_path" {
  description = "Path to private SSH key"
  type        = string
}
