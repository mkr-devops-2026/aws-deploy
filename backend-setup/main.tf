provider "aws" {
  region = "us-east-1"
}

# -------------------
# S3 bucket for tfstate
# -------------------
resource "aws_s3_bucket" "terraform_state" {
  bucket = "k8s-backend-terraform-state-us-east-1-2026"

  lifecycle {
    prevent_destroy = true
  }

  tags = {
    Name = "terraform-state-bucket"
  }
}

resource "aws_s3_bucket_versioning" "versioning" {
  bucket = aws_s3_bucket.terraform_state.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "encryption" {
  bucket = aws_s3_bucket.terraform_state.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# -------------------
# DynamoDB for locking
# -------------------
resource "aws_dynamodb_table" "terraform_locks" {
  name         = "terraform-lock-us-east"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "LockID"

  attribute {
    name = "LockID"
    type = "S"
  }

  lifecycle {
    prevent_destroy = true
  }

  tags = {
    Name = "terraform-lock-table"
  }
}
