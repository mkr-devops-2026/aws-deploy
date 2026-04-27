#!/bin/bash

# Setup S3 backend and DynamoDB locking for Terraform state
# This script creates the necessary AWS resources for state management

AWS_REGION="us-east-1"
S3_BUCKET="k8s-terraform-state-$(date +%s)"
DYNAMODB_TABLE="terraform-lock"

echo "Creating S3 bucket: $S3_BUCKET"
aws s3 mb s3://$S3_BUCKET --region $AWS_REGION

echo "Enabling versioning on S3 bucket"
aws s3api put-bucket-versioning \
  --bucket $S3_BUCKET \
  --versioning-configuration Status=Enabled \
  --region $AWS_REGION

echo "Enabling encryption on S3 bucket"
aws s3api put-bucket-encryption \
  --bucket $S3_BUCKET \
  --server-side-encryption-configuration '{
    "Rules": [{
      "ApplyServerSideEncryptionByDefault": {
        "SSEAlgorithm": "AES256"
      }
    }]
  }' \
  --region $AWS_REGION

echo "Blocking public access to S3 bucket"
aws s3api put-public-access-block \
  --bucket $S3_BUCKET \
  --public-access-block-configuration \
  "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true" \
  --region $AWS_REGION

echo "Creating DynamoDB table for state locking: $DYNAMODB_TABLE"
aws dynamodb create-table \
  --table-name $DYNAMODB_TABLE \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST \
  --region $AWS_REGION 2>/dev/null || echo "DynamoDB table might already exist"

echo ""
echo "===================================="
echo "Setup Complete!"
echo "===================================="
echo "S3 Bucket: $S3_BUCKET"
echo "DynamoDB Table: $DYNAMODB_TABLE"
echo "Region: $AWS_REGION"
echo ""
echo "Now update your backend.tf with:"
echo ""
echo 'backend "s3" {'
echo "  bucket         = \"$S3_BUCKET\""
echo '  key            = "k8s/terraform.tfstate"'
echo "  region         = \"$AWS_REGION\""
echo '  dynamodb_table = "'$DYNAMODB_TABLE'"'
echo '  encrypt        = true'
echo '}'
