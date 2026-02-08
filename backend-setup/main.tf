terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.region
}

# Data source to reference existing S3 bucket
data "aws_s3_bucket" "terraform_state" {
  bucket = var.state_bucket_name
}

# Data source to reference existing DynamoDB table
data "aws_dynamodb_table" "terraform_lock" {
  name = var.lock_table_name
}

# Output the S3 bucket name and DynamoDB table name
output "s3_bucket" {
  value       = data.aws_s3_bucket.terraform_state.id
  description = "S3 bucket name for Terraform state"
}

output "dynamodb_table" {
  value       = data.aws_dynamodb_table.terraform_lock.name
  description = "DynamoDB table name for state locking"
}

output "backend_config" {
  value = <<-EOT
backend "s3" {
  bucket         = "${data.aws_s3_bucket.terraform_state.id}"
  key            = "k8s/terraform.tfstate"
  region         = "${var.region}"
  dynamodb_table = "${data.aws_dynamodb_table.terraform_lock.name}"
  encrypt        = true
}
  EOT
  description = "Backend configuration to use in your k8s module"
}
