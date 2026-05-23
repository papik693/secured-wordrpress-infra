terraform {
  required_version = ">= 1.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
  }
}

# Get current AWS region
data "aws_region" "current" {}

# Get availability zones in current region
data "aws_availability_zones" "available" {
  state = "available"
}

module "wordpress_ecs_rds" {
  source = "../modules/wordpress"

  # Required variables
  name_prefix = "protected-wordpress"

  # VPC Configuration
  vpc_name           = "wordpress-vpc"
  vpc_cidr           = "10.0.0.0/16"
  availability_zones = slice(data.aws_availability_zones.available.names, 0, 2)
  private_subnet_cidrs = [
    "10.0.1.0/24",
    "10.0.2.0/24"
  ]
  public_subnet_cidrs = [
    "10.0.101.0/24",
    "10.0.102.0/24"
  ]
  enable_vpn_gateway = false
  single_nat_gateway = true

  # ALB Configuration
  alb_certificate_arn        = "arn:aws:acm:eu-west-1:149327014998:certificate/6e288d3b-e3be-406a-b18a-fa5f4fb1c7a1"
  health_check_path          = "/"
  enable_deletion_protection = false

  # WAF Configuration
  waf_rate_limit         = 2000
  enable_waf_logging     = true
  waf_log_retention_days = 7

  # RDS Configuration
  rds_engine_version        = "8.4.7"
  rds_instance_class        = "db.t3.small"
  rds_port                  = 3306
  rds_allocated_storage     = 20
  rds_max_allocated_storage = 100
  rds_storage_type          = "gp2"
  rds_database_name         = "wordpress"
  rds_username              = "admin"

  rds_backup_retention_period = 7
  rds_backup_window           = "03:00-04:00"
  rds_maintenance_window      = "mon:04:00-mon:05:00"
  rds_multi_az                = true
  rds_skip_final_snapshot     = true
  rds_create_parameter_group  = false
  rds_parameters              = []

  # ECS Configuration
  wordpress_image                      = "wordpress:latest"
  dashboard_backend_image              = "${module.wordpress_ecs_rds.backend_ecr_repository_url}:latest"
  dashboard_frontend_image             = "${module.wordpress_ecs_rds.frontend_ecr_repository_url}:latest"
  ecs_task_cpu                         = 512
  ecs_task_memory                      = 1024
  ecs_desired_count                    = 2
  dashboard_backend_desired_count      = 1
  dashboard_frontend_desired_count     = 1
  ecs_maximum_percent                  = 200
  ecs_minimum_healthy_percent          = 100
  enable_container_insights            = true
  log_retention_days                   = 7
  enable_ecs_exec                      = false
  use_fargate_spot                     = false
  wordpress_table_prefix               = "wp_"
  wordpress_extra_environment          = []
  dashboard_database_name              = "security_dashboard"
  dashboard_backend_domain             = "api.protectedwp.cloud"
  dashboard_frontend_domain            = "admin.protectedwp.cloud"
  dashboard_backend_health_check_path  = "/api/v1/health/"
  dashboard_frontend_health_check_path = "/"
  dashboard_backend_extra_environment  = []
  dashboard_frontend_extra_environment = []

  # Security observability services
  enable_cloudtrail          = true
  enable_aws_config          = true
  enable_guardduty           = true
  enable_security_hub        = true
  enable_vpc_flow_logs       = true
  vpc_flow_logs_traffic_type = "ALL"

  hosted_zone_id   = "Z08813351AC7WOT5KHI8S"
  wordpress_domain = "protectedwp.cloud"

  # Tags
  tags = {
    Environment = "production"
    Project     = "wordpress"
    ManagedBy   = "terraform"
  }
}

# Outputs
output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer"
  value       = module.wordpress_ecs_rds.alb_dns_name
}

output "vpc_id" {
  description = "ID of the VPC"
  value       = module.wordpress_ecs_rds.vpc_id
}

output "rds_endpoint" {
  description = "RDS instance endpoint"
  value       = module.wordpress_ecs_rds.rds_endpoint
  sensitive   = true
}

output "ecs_cluster_id" {
  description = "ID of the ECS cluster"
  value       = module.wordpress_ecs_rds.ecs_cluster_id
}

output "dashboard_backend_service_name" {
  description = "ECS service name for dashboard backend"
  value       = module.wordpress_ecs_rds.dashboard_backend_service_name
}

output "dashboard_frontend_service_name" {
  description = "ECS service name for dashboard frontend"
  value       = module.wordpress_ecs_rds.dashboard_frontend_service_name
}

output "rds_secret_arn" {
  description = "ARN of the RDS credentials secret in Secrets Manager"
  value       = module.wordpress_ecs_rds.rds_secret_arn
}

output "rds_secret_name" {
  description = "Name of the RDS credentials secret in Secrets Manager"
  value       = module.wordpress_ecs_rds.rds_secret_name
}

output "cloudtrail_arn" {
  description = "CloudTrail ARN"
  value       = module.wordpress_ecs_rds.cloudtrail_arn
}

output "guardduty_detector_id" {
  description = "GuardDuty detector ID"
  value       = module.wordpress_ecs_rds.guardduty_detector_id
}

output "security_logs_bucket_name" {
  description = "S3 bucket for security service logs"
  value       = module.wordpress_ecs_rds.security_logs_bucket_name
}

output "vpc_flow_logs_log_group_name" {
  description = "CloudWatch log group used by VPC Flow Logs"
  value       = module.wordpress_ecs_rds.vpc_flow_logs_log_group_name
}

output "backend_ecr_repository_url" {
  description = "URL of the backend ECR repository"
  value       = module.wordpress_ecs_rds.backend_ecr_repository_url
}

output "frontend_ecr_repository_url" {
  description = "URL of the frontend ECR repository"
  value       = module.wordpress_ecs_rds.frontend_ecr_repository_url
}
