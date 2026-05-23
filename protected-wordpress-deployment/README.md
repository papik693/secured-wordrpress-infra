# Installation of terraform

Download from:
https://developer.hashicorp.com/terraform/install

On windows: unpack to your folder, for example to C:\Program Files (x86)\Terraform\terraform.exe

and add to path (Powershell)
$currentPath = [Environment]::GetEnvironmentVariable("Path", "User"); if ($currentPath -notlike "*Terraform*") { $newPath = $currentPath + ";C:\Program Files (x86)\Terraform"; [Environment]::SetEnvironmentVariable("Path", $newPath, "User"); Write-Host "Added to PATH successfully!" } else { Write-Host "Already in PATH" }


# Installation of AWS CLI

https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html


aws configure
- provide keys
- region eu-west-1
- output json

________________________________________________________________________________



# Protected WordPress Deployment

This directory contains the Terraform configuration for deploying a protected WordPress application on AWS ECS with RDS MSSQL, Application Load Balancer, and WAF.

## Architecture

- **VPC**: Custom VPC with public and private subnets across 2 availability zones
- **ECS**: Fargate cluster running WordPress containers
- **RDS**: MSSQL database instance in private subnets with Multi-AZ
- **ALB**: Application Load Balancer in public subnets
- **WAF**: AWS WAF v2 with WordPress protection rules

## Prerequisites

1. AWS CLI configured with appropriate credentials
2. Terraform >= 1.0 installed
3. Appropriate AWS IAM permissions for creating resources

## Quick Start

1. Copy the example variables file (optional - only if you want to set a custom RDS password):
   ```bash
   cp terraform.tfvars.example terraform.tfvars
   ```

2. (Optional) Edit `terraform.tfvars` to set a custom RDS password. If you don't provide one, a random password will be automatically generated and stored in AWS Secrets Manager:
   ```hcl
   rds_password = "YourSecurePassword123!"
   ```

3. Initialize Terraform:
   ```bash
   terraform init
   ```

4. Review the execution plan:
   ```bash
   terraform plan
   ```

5. Apply the configuration:
   ```bash
   terraform apply
   ```

## Configuration

All configuration is in `main.tf` with default values. You can modify:

- **VPC CIDR and subnets**: Adjust `vpc_cidr`, `private_subnet_cidrs`, and `public_subnet_cidrs`
- **Availability Zones**: Automatically uses first 2 AZs in your region
- **RDS Settings**: Instance class, storage, backup retention, etc.
- **ECS Settings**: Task CPU/memory, desired count, container image
- **WAF Settings**: Rate limits, logging configuration
- **Tags**: Custom tags for all resources

## Important Notes

1. **RDS Password**: 
   - If not provided, a random 32-character password will be automatically generated
   - The password is stored in AWS Secrets Manager at: `{name_prefix}-rds-credentials`
   - You can retrieve it using: `aws secretsmanager get-secret-value --secret-id protected-wordpress-rds-credentials`
   - ECS tasks automatically have permission to read the secret
2. **HTTPS**: To enable HTTPS, uncomment and set `alb_certificate_arn` in `main.tf`
3. **Cost**: This creates resources that incur AWS charges (NAT Gateway, RDS, ECS, Secrets Manager, etc.)
4. **Final Snapshot**: By default, RDS will create a final snapshot on deletion. Set `rds_skip_final_snapshot = true` to disable.

## Outputs

After deployment, you can access:

- **ALB DNS Name**: Use this to access your WordPress site
- **VPC ID**: For reference or additional resources
- **RDS Endpoint**: Database connection endpoint (sensitive)
- **ECS Cluster ID**: For managing ECS resources
- **RDS Secret ARN**: ARN of the secret in Secrets Manager containing RDS credentials
- **RDS Secret Name**: Name of the secret in Secrets Manager

## Cleanup

To destroy all resources:

```bash
terraform destroy
```

**Warning**: This will delete all resources including the RDS database. Make sure you have backups if needed.

## Security Considerations

- **RDS Password**: Automatically generated and stored in AWS Secrets Manager (recommended)
- If you provide a custom password via `terraform.tfvars`, ensure the file is in `.gitignore`
- ECS tasks have IAM permissions to read the secret from Secrets Manager
- Enable HTTPS by providing an SSL certificate ARN
- Review WAF rules and adjust rate limits as needed
- Security groups are configured with least privilege access

## Retrieving RDS Password

If a random password was generated, retrieve it from Secrets Manager:

```bash
aws secretsmanager get-secret-value --secret-id protected-wordpress-rds-credentials --query SecretString --output text | jq -r .password
```

Or view all credentials:
```bash
aws secretsmanager get-secret-value --secret-id protected-wordpress-rds-credentials --query SecretString --output text | jq .
```
