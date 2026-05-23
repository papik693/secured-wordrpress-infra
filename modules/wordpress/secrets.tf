# Generate random password for RDS
resource "random_password" "rds_password" {
  length           = 32
  special          = true
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

# Generate random suffix for secret name to avoid conflicts during recreation
resource "random_id" "secret_suffix" {
  byte_length = 4
}

# AWS Secrets Manager Secret for RDS credentials
resource "aws_secretsmanager_secret" "rds_credentials" {
  name        = "${var.name_prefix}-rds-credentials-${random_id.secret_suffix.hex}"
  description = "RDS database credentials for WordPress"

  tags = merge(
    var.tags,
    {
      Name = "${var.name_prefix}-rds-credentials-${random_id.secret_suffix.hex}"
    }
  )
}

# Store RDS credentials in Secrets Manager
# Note: This will be updated after RDS is created with the actual endpoint
resource "aws_secretsmanager_secret_version" "rds_credentials" {
  secret_id = aws_secretsmanager_secret.rds_credentials.id
  secret_string = jsonencode({
    username = var.rds_username
    password = var.rds_password != null ? var.rds_password : random_password.rds_password.result
    engine   = "mysql"
    host     = aws_db_instance.wordpress.endpoint
    port     = aws_db_instance.wordpress.port
    dbname   = var.rds_database_name
    dashboard_dbname = var.dashboard_database_name
  })

  depends_on = [aws_db_instance.wordpress]
}

# IAM Policy for ECS task execution role to read the secret
resource "aws_iam_role_policy" "ecs_task_execution_secrets" {
  name = "${var.name_prefix}-ecs-secrets-access"
  role = aws_iam_role.ecs_task_execution.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret"
        ]
        Resource = aws_secretsmanager_secret.rds_credentials.arn
      }
    ]
  })
}
