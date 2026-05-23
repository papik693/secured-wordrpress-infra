# WordPress on ECS with RDS MySQL Module

This Terraform module deploys a complete WordPress application on AWS ECS (Fargate) with an RDS MySQL database, Application Load Balancer, and WAF protection.

## Architecture

- **VPC**: Created using the standard AWS VPC module with public and private subnets
- **ECS**: Fargate cluster running WordPress containers
- **RDS**: MySQL database instance in private subnets
- **ALB**: Application Load Balancer with optional HTTPS support
- **WAF**: AWS WAF v2 with managed rules for WordPress protection

## Features

- Highly available architecture with Multi-AZ RDS
- Security groups configured for least privilege access
- WAF with WordPress-specific protection rules
- CloudWatch logging and monitoring
- Optional ECS Exec for debugging
- Support for Fargate Spot for cost optimization

## Usage

```hcl
module "wordpress" {
  source = "./modules/wordpress"

  name_prefix = "my-wordpress"
  vpc_name    = "wordpress-vpc"
  vpc_cidr    = "10.0.0.0/16"

  availability_zones   = ["us-east-1a", "us-east-1b"]
  private_subnet_cidrs = ["10.0.1.0/24", "10.0.2.0/24"]
  public_subnet_cidrs  = ["10.0.101.0/24", "10.0.102.0/24"]

  rds_password = "YourSecurePassword123!"

  # Optional: Enable HTTPS
  alb_certificate_arn = "arn:aws:acm:us-east-1:123456789012:certificate/xxxxx"

  tags = {
    Environment = "production"
    Project     = "wordpress"
  }
}
```

## Requirements

| Name | Version |
|------|---------|
| terraform | >= 1.0 |
| aws | ~> 5.0 |

## Providers

| Name | Version |
|------|---------|
| aws | ~> 5.0 |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| name_prefix | Prefix for naming resources | `string` | n/a | yes |
| availability_zones | List of availability zones | `list(string)` | n/a | yes |
| private_subnet_cidrs | CIDR blocks for private subnets | `list(string)` | n/a | yes |
| public_subnet_cidrs | CIDR blocks for public subnets | `list(string)` | n/a | yes |
| rds_password | RDS master password (optional, generated if omitted) | `string` | `null` | no |
| vpc_name | Name of the VPC | `string` | `"wordpress-vpc"` | no |
| vpc_cidr | CIDR block for VPC | `string` | `"10.0.0.0/16"` | no |
| enable_vpn_gateway | Enable VPN Gateway | `bool` | `false` | no |
| single_nat_gateway | Use single NAT Gateway for all private subnets | `bool` | `false` | no |
| alb_certificate_arn | ARN of the SSL certificate for HTTPS listener | `string` | `null` | no |
| health_check_path | Health check path for target group | `string` | `"/"` | no |
| enable_deletion_protection | Enable deletion protection for ALB | `bool` | `false` | no |
| waf_rate_limit | Rate limit for WAF rate-based rule | `number` | `2000` | no |
| enable_waf_logging | Enable WAF logging to CloudWatch | `bool` | `true` | no |
| waf_log_retention_days | Number of days to retain WAF logs | `number` | `7` | no |
| rds_engine_version | MySQL engine version (full), e.g. `8.4.7` | `string` | `"8.4.7"` | no |
| rds_instance_class | RDS MySQL instance class | `string` | `"db.t3.small"` | no |
| rds_allocated_storage | RDS allocated storage in GB | `number` | `20` | no |
| rds_max_allocated_storage | RDS maximum allocated storage for autoscaling in GB | `number` | `100` | no |
| rds_storage_type | RDS storage type | `string` | `"gp3"` | no |
| rds_database_name | RDS database name | `string` | `"wordpress"` | no |
| rds_username | RDS master username | `string` | `"admin"` | no |
| rds_backup_retention_period | RDS backup retention period in days | `number` | `7` | no |
| rds_backup_window | RDS backup window | `string` | `"03:00-04:00"` | no |
| rds_maintenance_window | RDS maintenance window | `string` | `"mon:04:00-mon:05:00"` | no |
| rds_multi_az | Enable RDS Multi-AZ deployment | `bool` | `true` | no |
| rds_skip_final_snapshot | Skip final snapshot when destroying RDS | `bool` | `false` | no |
| rds_performance_insights_enabled | Enable RDS Performance Insights | `bool` | `false` | no |
| wordpress_image | Docker image for WordPress container | `string` | `"wordpress:latest"` | no |
| ecs_task_cpu | CPU units for ECS task (1024 = 1 vCPU) | `number` | `512` | no |
| ecs_task_memory | Memory for ECS task in MB | `number` | `1024` | no |
| ecs_desired_count | Desired number of ECS tasks | `number` | `2` | no |
| ecs_maximum_percent | Maximum percent of tasks during deployment | `number` | `200` | no |
| ecs_minimum_healthy_percent | Minimum healthy percent of tasks during deployment | `number` | `100` | no |
| enable_container_insights | Enable CloudWatch Container Insights | `bool` | `true` | no |
| log_retention_days | Number of days to retain CloudWatch logs | `number` | `7` | no |
| enable_ecs_exec | Enable ECS Exec for debugging | `bool` | `false` | no |
| use_fargate_spot | Use Fargate Spot for cost savings | `bool` | `false` | no |
| wordpress_table_prefix | WordPress database table prefix | `string` | `"wp_"` | no |
| tags | Tags to apply to all resources | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| vpc_id | ID of the VPC |
| vpc_cidr_block | CIDR block of the VPC |
| private_subnet_ids | IDs of the private subnets |
| public_subnet_ids | IDs of the public subnets |
| alb_arn | ARN of the Application Load Balancer |
| alb_dns_name | DNS name of the Application Load Balancer |
| alb_zone_id | Zone ID of the Application Load Balancer |
| alb_target_group_arn | ARN of the target group |
| waf_web_acl_id | ID of the WAF Web ACL |
| waf_web_acl_arn | ARN of the WAF Web ACL |
| rds_endpoint | RDS instance endpoint |
| rds_address | RDS instance address |
| rds_port | RDS instance port |
| rds_database_name | RDS database name |
| ecs_cluster_id | ID of the ECS cluster |
| ecs_cluster_arn | ARN of the ECS cluster |
| ecs_service_name | Name of the ECS service |
| ecs_service_id | ID of the ECS service |
| ecs_task_definition_arn | ARN of the ECS task definition |
| alb_security_group_id | ID of the ALB security group |
| ecs_tasks_security_group_id | ID of the ECS tasks security group |
| rds_security_group_id | ID of the RDS security group |

## Security Considerations

1. **RDS Password**: Store the RDS password securely using AWS Secrets Manager or Terraform variables with sensitive flag
2. **HTTPS**: Always use HTTPS in production by providing an `alb_certificate_arn`
3. **WAF Rules**: Review and customize WAF rules based on your application needs
4. **Security Groups**: Security groups are configured with least privilege access
5. **Network Isolation**: RDS is deployed in private subnets and not publicly accessible

## Notes

- The module uses the standard AWS VPC module (`terraform-aws-modules/vpc/aws`)
- WordPress data persistence: Consider adding EFS for persistent storage if needed
- For production, consider using AWS Secrets Manager for database credentials
- WAF logging is enabled by default to CloudWatch Logs
- Container Insights is enabled by default for better observability

## License

This module is provided as-is for use in your infrastructure.
