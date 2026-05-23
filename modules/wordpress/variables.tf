variable "name_prefix" {
  description = "Prefix for naming resources"
  type        = string
}

variable "vpc_name" {
  description = "Name of the VPC"
  type        = string
  default     = "wordpress-vpc"
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zones" {
  description = "List of availability zones"
  type        = list(string)
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets"
  type        = list(string)
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets"
  type        = list(string)
}

variable "enable_vpn_gateway" {
  description = "Enable VPN Gateway"
  type        = bool
  default     = false
}

variable "single_nat_gateway" {
  description = "Use single NAT Gateway for all private subnets"
  type        = bool
  default     = false
}

# ALB Variables
variable "alb_certificate_arn" {
  description = "ARN of the SSL certificate for HTTPS listener (optional)"
  type        = string
  default     = null
}

variable "health_check_path" {
  description = "Health check path for target group"
  type        = string
  default     = "/"
}

variable "enable_deletion_protection" {
  description = "Enable deletion protection for ALB"
  type        = bool
  default     = false
}

# WAF Variables
variable "waf_rate_limit" {
  description = "Rate limit for WAF rate-based rule (requests per 5 minutes)"
  type        = number
  default     = 2000
}

variable "enable_waf_logging" {
  description = "Enable WAF logging to CloudWatch"
  type        = bool
  default     = true
}

variable "waf_log_retention_days" {
  description = "Number of days to retain WAF logs"
  type        = number
  default     = 7
}

variable "rds_engine_version" {
  description = "MySQL engine version (full), e.g. 8.4.7 or 8.0.35"
  type        = string
  default     = "8.4.7"
}

variable "rds_instance_class" {
  description = "RDS MySQL instance class"
  type        = string
  default     = "db.t3.small"
}

variable "rds_allocated_storage" {
  description = "RDS allocated storage in GB"
  type        = number
  default     = 20
}

variable "rds_max_allocated_storage" {
  description = "RDS maximum allocated storage for autoscaling in GB"
  type        = number
  default     = 100
}

variable "rds_storage_type" {
  description = "RDS storage type"
  type        = string
  default     = "gp3"
}

variable "rds_port" {
  description = "RDS MySQL port"
  type        = number
  default     = 3306
}

variable "rds_database_name" {
  description = "RDS database name"
  type        = string
  default     = "wordpress"
}

variable "rds_username" {
  description = "RDS master username"
  type        = string
  default     = "admin"
}

variable "rds_password" {
  description = "RDS master password (optional - if not provided, a random password will be generated and stored in Secrets Manager)"
  type        = string
  sensitive   = true
  default     = null
}

variable "rds_backup_retention_period" {
  description = "RDS backup retention period in days"
  type        = number
  default     = 7
}

variable "rds_backup_window" {
  description = "RDS backup window"
  type        = string
  default     = "03:00-04:00"
}

variable "rds_maintenance_window" {
  description = "RDS maintenance window"
  type        = string
  default     = "mon:04:00-mon:05:00"
}

variable "rds_multi_az" {
  description = "Enable RDS Multi-AZ deployment"
  type        = bool
  default     = true
}

variable "rds_skip_final_snapshot" {
  description = "Skip final snapshot when destroying RDS"
  type        = bool
  default     = false
}

variable "rds_performance_insights_enabled" {
  description = "Enable RDS Performance Insights"
  type        = bool
  default     = false
}

variable "rds_create_parameter_group" {
  description = "Create custom RDS parameter group"
  type        = bool
  default     = false
}

variable "rds_parameters" {
  description = "List of RDS parameters to set"
  type = list(object({
    name  = string
    value = string
  }))
  default = []
}

# ECS Variables
variable "wordpress_image" {
  description = "Docker image for WordPress container"
  type        = string
  default     = "wordpress:latest"
}

variable "ecs_task_cpu" {
  description = "CPU units for ECS task (1024 = 1 vCPU)"
  type        = number
  default     = 512
}

variable "ecs_task_memory" {
  description = "Memory for ECS task in MB"
  type        = number
  default     = 1024
}

variable "ecs_desired_count" {
  description = "Desired number of ECS tasks"
  type        = number
  default     = 2
}

variable "ecs_maximum_percent" {
  description = "Maximum percent of tasks during deployment"
  type        = number
  default     = 200
}

variable "ecs_minimum_healthy_percent" {
  description = "Minimum healthy percent of tasks during deployment"
  type        = number
  default     = 100
}

variable "enable_container_insights" {
  description = "Enable CloudWatch Container Insights"
  type        = bool
  default     = true
}

variable "log_retention_days" {
  description = "Number of days to retain CloudWatch logs"
  type        = number
  default     = 7
}

variable "enable_ecs_exec" {
  description = "Enable ECS Exec for debugging"
  type        = bool
  default     = false
}

variable "use_fargate_spot" {
  description = "Use Fargate Spot for cost savings"
  type        = bool
  default     = false
}

variable "wordpress_table_prefix" {
  description = "WordPress database table prefix"
  type        = string
  default     = "wp_"
}

variable "wordpress_extra_environment" {
  description = "Extra environment variables for WordPress container"
  type = list(object({
    name  = string
    value = string
  }))
  default = []
}

# Dashboard application variables
variable "dashboard_backend_image" {
  description = "Docker image for dashboard backend container (placeholder can be nginx)"
  type        = string
  default     = "nginx:alpine"
}

variable "dashboard_frontend_image" {
  description = "Docker image for dashboard frontend container (placeholder can be nginx)"
  type        = string
  default     = "nginx:alpine"
}

variable "dashboard_backend_desired_count" {
  description = "Desired number of ECS tasks for dashboard backend"
  type        = number
  default     = 1
}

variable "dashboard_frontend_desired_count" {
  description = "Desired number of ECS tasks for dashboard frontend"
  type        = number
  default     = 1
}

variable "dashboard_database_name" {
  description = "Database name for dashboard application (same RDS instance as WordPress)"
  type        = string
  default     = "security_dashboard"
}

variable "dashboard_backend_cpu" {
  description = "CPU units for dashboard backend ECS task (1024 = 1 vCPU)"
  type        = number
  default     = 1024
}

variable "dashboard_backend_memory" {
  description = "Memory for dashboard backend ECS task in MB"
  type        = number
  default     = 2048
}

variable "dashboard_frontend_cpu" {
  description = "CPU units for dashboard frontend ECS task"
  type        = number
  default     = 256
}

variable "dashboard_frontend_memory" {
  description = "Memory for dashboard frontend ECS task in MB"
  type        = number
  default     = 512
}

variable "dashboard_backend_domain" {
  description = "Domain name for dashboard backend (optional, e.g. api.example.com). If not set and wordpress_domain is set, defaults to api.<wordpress_domain>."
  type        = string
  default     = null
}

variable "dashboard_frontend_domain" {
  description = "Domain name for dashboard frontend (optional, e.g. admin.example.com). If not set and wordpress_domain is set, defaults to admin.<wordpress_domain>."
  type        = string
  default     = null
}

variable "dashboard_backend_health_check_path" {
  description = "Health check path for dashboard backend target group"
  type        = string
  default     = "/api/v1/health/"
}

variable "dashboard_frontend_health_check_path" {
  description = "Health check path for dashboard frontend target group"
  type        = string
  default     = "/"
}

variable "dashboard_backend_extra_environment" {
  description = "Extra environment variables for dashboard backend container"
  type = list(object({
    name  = string
    value = string
  }))
  default = []
}

variable "dashboard_frontend_extra_environment" {
  description = "Extra environment variables for dashboard frontend container"
  type = list(object({
    name  = string
    value = string
  }))
  default = []
}

# Security observability services
variable "enable_cloudtrail" {
  description = "Enable AWS CloudTrail for account activity auditing"
  type        = bool
  default     = true
}

variable "enable_aws_config" {
  description = "Enable AWS Config for resource configuration tracking"
  type        = bool
  default     = true
}

variable "enable_guardduty" {
  description = "Enable Amazon GuardDuty detector"
  type        = bool
  default     = true
}

variable "enable_security_hub" {
  description = "Enable AWS Security Hub"
  type        = bool
  default     = true
}

variable "security_logs_retention_days" {
  description = "Retention days for security CloudWatch log groups"
  type        = number
  default     = 90
}

variable "enable_vpc_flow_logs" {
  description = "Enable VPC Flow Logs for network traffic visibility"
  type        = bool
  default     = true
}

variable "vpc_flow_logs_traffic_type" {
  description = "Traffic type to capture in VPC Flow Logs (ACCEPT, REJECT, or ALL)"
  type        = string
  default     = "ALL"
}

variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default     = {}
}

# Route53 Variables
variable "hosted_zone_id" {
  description = "Route53 hosted zone ID for the WordPress domain (optional)"
  type        = string
  default     = null
}

variable "wordpress_domain" {
  description = "Domain name for the WordPress application (optional - if provided with hosted_zone_id, creates Route53 record)"
  type        = string
  default     = null
}
