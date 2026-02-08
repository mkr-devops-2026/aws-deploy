# AWS Cleanup & Terraform State Setup

## Step 1: Manual AWS Cleanup (One-time)

Delete existing resources from AWS Console to start fresh:

1. **Delete instances** (Master & Worker):
   - Instance IDs: `i-00f2ead3bd07f6973`, `i-07a115849c12cd84a`, `i-0cf7cd69b38e1e63b`
   - Go to EC2 → Instances → Select all → Instance State → Terminate

2. **Delete VPC** (this will cascade delete subnet, IGW, route tables):
   - VPC ID: `vpc-0c3813fae4b894340`
   - Go to VPC → Your VPCs → Select VPC → Delete
   - This will automatically delete associated resources

3. **Verify deletion** (should show no resources in ap-south-1)

## Step 2: Backend Setup (Automatic in Workflow)

The GitHub Actions workflow will:
- ✓ Create S3 bucket `k8s-terraform-state` in `ap-south-1`
- ✓ Create DynamoDB table `terraform-lock` in `ap-south-1`
- ✓ Store Terraform state in S3 for persistence

## Step 3: Deploy via Workflow

1. Go to GitHub Actions → "Terraform K8s Infra" workflow
2. Click "Run workflow"
3. Select action: **apply**
4. Watch logs - Terraform will create:
   - VPC (10.0.0.0/16)
   - Subnet (10.0.1.0/24)
   - Security Group
   - IGW & Route Table
   - Master instance (t3.micro)
   - Worker instances (2x t3.micro)
   - 25GB root volumes on all instances

## Step 4: Future Operations

**Plan only** (no changes):
- Workflow action: `plan`
- Shows what would change

**Destroy** (remove all):
- Workflow action: `destroy`
- Terraform will use state file from S3 to delete everything

## State File Location
- **S3 Bucket**: `k8s-terraform-state`
- **State Key**: `k8s/terraform.tfstate`
- **Region**: `ap-south-1`
- **Lock Table**: `terraform-lock` (DynamoDB)
