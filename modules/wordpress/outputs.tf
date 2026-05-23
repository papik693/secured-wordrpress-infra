# VPC Outputs
output "vpc_id" {
  description = "ID of the VPC"
  value       = module.vpc.vpc_id
}

output "vpc_cidr_block" {
  description = "CIDR block of the VPC"
  value       = module.vpc.vpc_cidr_block
}

output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = module.vpc.private_subnets
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = module.vpc.public_subnets
}

# ALB Outputs
output "alb_arn" {
  description = "ARN of the Application Load Balancer"
  value       = aws_lb.main.arn
}

output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer"
  value       = aws_lb.main.dns_name
}

output "alb_zone_id" {
  description = "Zone ID of the Application Load Balancer"
  value       = aws_lb.main.zone_id
}

output "alb_target_group_arn" {
  description = "ARN of the target group"
  value       = aws_lb_target_group.wordpress.arn
}

output "dashboard_backend_target_group_arn" {
  description = "ARN of the dashboard backend target group"
  value       = aws_lb_target_group.dashboard_backend.arn
}

output "dashboard_frontend_target_group_arn" {
  description = "ARN of the dashboard frontend target group"
  value       = aws_lb_target_group.dashboard_frontend.arn
}

# WAF Outputs
output "waf_web_acl_id" {
  description = "ID of the WAF Web ACL"
  value       = aws_wafv2_web_acl.main.id
}

output "waf_web_acl_arn" {
  description = "ARN of the WAF Web ACL"
  value       = aws_wafv2_web_acl.main.arn
}

# RDS Outputs
output "rds_endpoint" {
  description = "RDS instance endpoint"
  value       = aws_db_instance.wordpress.endpoint
  sensitive   = true
}

output "rds_address" {
  description = "RDS instance address"
  value       = aws_db_instance.wordpress.address
  sensitive   = true
}

output "rds_port" {
  description = "RDS instance port"
  value       = aws_db_instance.wordpress.port
}

output "rds_database_name" {
  description = "RDS database name"
  value       = aws_db_instance.wordpress.db_name
}

output "rds_username" {
  description = "RDS master username"
  value       = aws_db_instance.wordpress.username
  sensitive   = true
}

# ECS Outputs
output "ecs_cluster_id" {
  description = "ID of the ECS cluster"
  value       = aws_ecs_cluster.main.id
}

output "ecs_cluster_arn" {
  description = "ARN of the ECS cluster"
  value       = aws_ecs_cluster.main.arn
}

output "ecs_service_name" {
  description = "Name of the ECS service"
  value       = aws_ecs_service.wordpress.name
}

output "ecs_service_id" {
  description = "ID of the ECS service"
  value       = aws_ecs_service.wordpress.id
}

output "ecs_task_definition_arn" {
  description = "ARN of the ECS task definition"
  value       = aws_ecs_task_definition.wordpress.arn
}

output "dashboard_backend_service_name" {
  description = "Name of the dashboard backend ECS service"
  value       = aws_ecs_service.dashboard_backend.name
}

output "dashboard_frontend_service_name" {
  description = "Name of the dashboard frontend ECS service"
  value       = aws_ecs_service.dashboard_frontend.name
}

output "dashboard_backend_task_definition_arn" {
  description = "ARN of the dashboard backend task definition"
  value       = aws_ecs_task_definition.dashboard_backend.arn
}

output "dashboard_frontend_task_definition_arn" {
  description = "ARN of the dashboard frontend task definition"
  value       = aws_ecs_task_definition.dashboard_frontend.arn
}

# Security Group Outputs
output "alb_security_group_id" {
  description = "ID of the ALB security group"
  value       = aws_security_group.alb.id
}

output "ecs_tasks_security_group_id" {
  description = "ID of the ECS tasks security group"
  value       = aws_security_group.ecs_tasks.id
}

output "rds_security_group_id" {
  description = "ID of the RDS security group"
  value       = aws_security_group.rds.id
}

# Secrets Manager Outputs
output "rds_secret_arn" {
  description = "ARN of the RDS credentials secret in Secrets Manager"
  value       = aws_secretsmanager_secret.rds_credentials.arn
}

output "rds_secret_name" {
  description = "Name of the RDS credentials secret in Secrets Manager"
  value       = aws_secretsmanager_secret.rds_credentials.name
}

# Security services outputs
output "cloudtrail_arn" {
  description = "ARN of CloudTrail trail (if enabled)"
  value       = var.enable_cloudtrail ? aws_cloudtrail.main[0].arn : null
}

output "guardduty_detector_id" {
  description = "GuardDuty detector ID (if enabled)"
  value       = var.enable_guardduty ? aws_guardduty_detector.main[0].id : null
}

output "security_hub_enabled" {
  description = "Whether Security Hub is enabled"
  value       = var.enable_security_hub
}

output "security_logs_bucket_name" {
  description = "S3 bucket name for CloudTrail/Config logs (if enabled)"
  value       = local.enable_security_logs_bucket ? aws_s3_bucket.security_logs[0].id : null
}

output "vpc_flow_logs_log_group_name" {
  description = "CloudWatch Log Group name for VPC Flow Logs (if enabled)"
  value       = var.enable_vpc_flow_logs ? aws_cloudwatch_log_group.vpc_flow_logs[0].name : null
}

output "vpc_flow_log_id" {
  description = "VPC Flow Log ID (if enabled)"
  value       = var.enable_vpc_flow_logs ? aws_flow_log.vpc[0].id : null
}

# Route53 Outputs
output "wordpress_domain" {
  description = "Domain name for the WordPress application"
  value       = var.wordpress_domain
}

output "wordpress_url" {
  description = "Full URL for the WordPress application"
  value       = var.wordpress_domain != null ? (var.alb_certificate_arn != null ? "https://${var.wordpress_domain}" : "http://${var.wordpress_domain}") : null
}

output "route53_record_fqdn" {
  description = "FQDN of the Route53 record (if created)"
  value       = var.hosted_zone_id != null && var.wordpress_domain != null ? aws_route53_record.wordpress[0].fqdn : null
}

output "dashboard_backend_domain" {
  description = "Domain name for dashboard backend"
  value       = var.dashboard_backend_domain != null ? var.dashboard_backend_domain : (var.wordpress_domain != null ? "api.${var.wordpress_domain}" : null)
}

output "dashboard_frontend_domain" {
  description = "Domain name for dashboard frontend"
  value       = var.dashboard_frontend_domain != null ? var.dashboard_frontend_domain : (var.wordpress_domain != null ? "admin.${var.wordpress_domain}" : null)
}

# ECR Outputs
output "backend_ecr_repository_url" {
  description = "URL of the backend ECR repository"
  value       = aws_ecr_repository.backend.repository_url
}

output "frontend_ecr_repository_url" {
  description = "URL of the frontend ECR repository"
  value       = aws_ecr_repository.frontend.repository_url
}
