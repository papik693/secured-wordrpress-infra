# DB Subnet Group
resource "aws_db_subnet_group" "main" {
  name       = "${var.name_prefix}-db-subnet-group"
  subnet_ids = module.vpc.private_subnets

  tags = merge(
    var.tags,
    {
      Name = "${var.name_prefix}-db-subnet-group"
    }
  )
}

# RDS Database Instance
resource "aws_db_instance" "wordpress" {
  identifier = "${var.name_prefix}-db"

  engine = "mysql"
  # Use a full MySQL engine version, for example "8.4.7" or "8.0.35"
  engine_version = var.rds_engine_version
  instance_class = var.rds_instance_class

  allocated_storage     = var.rds_allocated_storage
  max_allocated_storage = var.rds_max_allocated_storage
  storage_type          = var.rds_storage_type
  storage_encrypted     = true

  db_name  = var.rds_database_name
  username = var.rds_username
  password = var.rds_password != null ? var.rds_password : random_password.rds_password.result

  vpc_security_group_ids = [aws_security_group.rds.id]
  db_subnet_group_name   = aws_db_subnet_group.main.name
  parameter_group_name   = var.rds_create_parameter_group ? aws_db_parameter_group.main[0].name : null

  backup_retention_period = var.rds_backup_retention_period
  backup_window           = var.rds_backup_window
  maintenance_window      = var.rds_maintenance_window

  multi_az                  = var.rds_multi_az
  publicly_accessible       = false
  skip_final_snapshot       = var.rds_skip_final_snapshot
  final_snapshot_identifier = var.rds_skip_final_snapshot ? null : "${var.name_prefix}-final-snapshot-${formatdate("YYYY-MM-DD-hhmm", timestamp())}"

  enabled_cloudwatch_logs_exports = ["error", "general", "slowquery"]

  performance_insights_enabled          = var.rds_performance_insights_enabled
  performance_insights_retention_period = var.rds_performance_insights_enabled ? 7 : null

  tags = merge(
    var.tags,
    {
      Name = "${var.name_prefix}-db"
    }
  )
}

# RDS Parameter Group (optional customization)
resource "aws_db_parameter_group" "main" {
  count = var.rds_create_parameter_group ? 1 : 0

  name = "${var.name_prefix}-db-params"
  # MySQL parameter group family uses major.minor, e.g. "mysql8.0" or "mysql8.4"
  family = "mysql${join(".", slice(split(".", var.rds_engine_version), 0, 2))}"

  dynamic "parameter" {
    for_each = var.rds_parameters
    content {
      name  = parameter.value.name
      value = parameter.value.value
    }
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.name_prefix}-db-params"
    }
  )
}
