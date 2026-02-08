terraform {
  backend "s3" {
    bucket         = "k8s-terraform-state"
    key            = "k8s/terraform.tfstate"
    region         = "eu-west-1"
    encrypt        = true
    skip_credentials_validation = true
    skip_region_validation      = true
  }
}
