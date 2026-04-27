#!/bin/bash
set -e

# Resource IDs
SUBNET_ID="subnet-0109df27a68de75ed"
SG_ID="sg-019180622c74b3453"
MASTER_ID_1="i-00f2ead3bd07f6973"
WORKER_ID_1="i-07a115849c12cd84a"
WORKER_ID_2="i-0cf7cd69b38e1e63b"

cd modules/k8s

# Set AWS region to match where resources were created
export AWS_DEFAULT_REGION=ap-south-1

# Initialize Terraform with reconfigure flag
echo "Initializing Terraform..."
terraform init -reconfigure

echo "Importing Subnet..."
terraform import -lock=false aws_subnet.k8s_subnet $SUBNET_ID

echo "Importing Security Group..."
terraform import -lock=false aws_security_group.k8s_sg $SG_ID

echo "Importing Master instance..."
terraform import -lock=false 'aws_instance.master[0]' $MASTER_ID_1

echo "Importing Worker instances..."
terraform import -lock=false 'aws_instance.worker[0]' $WORKER_ID_1
terraform import -lock=false 'aws_instance.worker[1]' $WORKER_ID_2

echo "Import complete! VPC will be manually deleted from AWS."
echo "Run 'terraform plan' to verify."