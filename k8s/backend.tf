terraform {
  backend "s3" {
    bucket         = "k8s-backend-terraform-state-us-east-1-2026"
    key            = "k8s/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "terraform-lock-us-east"
    encrypt        = true
  }
}
