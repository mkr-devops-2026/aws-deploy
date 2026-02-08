terraform {
  # Using local state temporarily for destroy
  # Uncomment below to use S3 backend after destroy is complete
  # backend "s3" {
  #   bucket         = "k8s-terraform-state"
  #   key            = "k8s/terraform.tfstate"
  #   region         = "us-east-1"
  #   encrypt        = true
  #   dynamodb_table = "terraform-lock"
  #   skip_credentials_validation = true
  #   skip_region_validation      = true
  # }
}
