terraform {
  backend "s3" {
    bucket         = "k8s-terraform-state"
    key            = "k8s/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "terraform-lock"
    encrypt        = true
  }
}
