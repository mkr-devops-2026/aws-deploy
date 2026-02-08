terraform {
  backend "s3" {
    bucket         = "k8s-terraform-state"
    key            = "k8s/terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "terraform-lock"
    skip_credentials_validation = true
    skip_region_validation      = true
  }
}
