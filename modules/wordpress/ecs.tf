resource "aws_ecs_cluster" "main" {
  name = "${var.name_prefix}-cluster"

  setting {
    name  = "containerInsights"
    value = var.enable_container_insights ? "enabled" : "disabled"
  }

  tags = var.tags
}

resource "aws_ecs_cluster_capacity_providers" "main" {
  cluster_name = aws_ecs_cluster.main.name

  capacity_providers = ["FARGATE", "FARGATE_SPOT"]

  default_capacity_provider_strategy {
    capacity_provider = var.use_fargate_spot ? "FARGATE_SPOT" : "FARGATE"
    weight            = 1
  }
}

resource "aws_cloudwatch_log_group" "ecs" {
  name              = "/ecs/${var.name_prefix}"
  retention_in_days = var.log_retention_days

  tags = var.tags
}

resource "aws_iam_role" "ecs_task_execution" {
  name = "${var.name_prefix}-ecs-task-execution-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }
      }
    ]
  })

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "ecs_task_execution" {
  role       = aws_iam_role.ecs_task_execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

resource "aws_iam_role" "ecs_task" {
  name = "${var.name_prefix}-ecs-task-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }
      }
    ]
  })

  tags = var.tags
}

resource "aws_ecs_task_definition" "wordpress" {
  family                   = "${var.name_prefix}-wordpress"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = var.ecs_task_cpu
  memory                   = var.ecs_task_memory
  execution_role_arn       = aws_iam_role.ecs_task_execution.arn
  task_role_arn            = aws_iam_role.ecs_task.arn

  container_definitions = jsonencode([
    {
      name  = "wordpress"
      image = var.wordpress_image

      essential = true

      portMappings = [
        {
          containerPort = 80
          protocol      = "tcp"
        }
      ]

      environment = concat(
        [
          {
            name  = "WORDPRESS_DB_HOST"
            value = aws_db_instance.wordpress.endpoint
          },
          {
            name  = "WORDPRESS_DB_NAME"
            value = var.rds_database_name
          },
          {
            name  = "WORDPRESS_DB_USER"
            value = var.rds_username
          },
          {
            name  = "WORDPRESS_DB_PASSWORD"
            value = var.rds_password != null ? var.rds_password : random_password.rds_password.result
          },
          {
            name  = "WORDPRESS_DB_PORT"
            value = tostring(var.rds_port)
          },
          {
            name  = "WORDPRESS_TABLE_PREFIX"
            value = var.wordpress_table_prefix
          }
        ],
        var.wordpress_extra_environment
      )

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.ecs.name
          "awslogs-region"        = data.aws_region.current.name
          "awslogs-stream-prefix" = "ecs"
        }
      }

      healthCheck = {
        command     = ["CMD-SHELL", "curl -f http://localhost:80/ || exit 1"]
        interval    = 30
        timeout     = 5
        retries     = 3
        startPeriod = 60
      }
    }
  ])

  tags = var.tags
}

resource "aws_ecs_service" "wordpress" {
  name            = "${var.name_prefix}-wordpress-service"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.wordpress.arn
  desired_count   = var.ecs_desired_count
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = module.vpc.private_subnets
    security_groups  = [aws_security_group.ecs_tasks.id]
    assign_public_ip = false
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.wordpress.arn
    container_name   = "wordpress"
    container_port   = 80
  }

  deployment_maximum_percent         = var.ecs_maximum_percent
  deployment_minimum_healthy_percent = var.ecs_minimum_healthy_percent

  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  enable_execute_command = var.enable_ecs_exec

  depends_on = [
    aws_lb_listener.http,
    aws_lb_listener.https,
    aws_lb_listener_rule.dashboard_backend,
    aws_lb_listener_rule.dashboard_frontend,
  ]

  tags = var.tags
}

locals {
  app_listener_arn = var.alb_certificate_arn != null ? aws_lb_listener.https[0].arn : aws_lb_listener.http.arn
  dashboard_backend_host = var.dashboard_backend_domain != null ? var.dashboard_backend_domain : (
    var.wordpress_domain != null ? "api.${var.wordpress_domain}" : null
  )
  dashboard_frontend_host = var.dashboard_frontend_domain != null ? var.dashboard_frontend_domain : (
    var.wordpress_domain != null ? "admin.${var.wordpress_domain}" : null
  )
}

resource "aws_ecs_task_definition" "dashboard_backend" {
  family                   = "${var.name_prefix}-dashboard-backend"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = var.dashboard_backend_cpu
  memory                   = var.dashboard_backend_memory
  execution_role_arn       = aws_iam_role.ecs_task_execution.arn
  task_role_arn            = aws_iam_role.ecs_task.arn

  container_definitions = jsonencode([
    {
      name      = "dashboard-backend"
      image     = var.dashboard_backend_image
      essential = true
      portMappings = [
        {
          containerPort = 8000
          protocol      = "tcp"
        }
      ]
      environment = concat(
        [
          {
            name  = "DATABASE_URL"
            value = "mysql://${var.rds_username}:${var.rds_password != null ? var.rds_password : random_password.rds_password.result}@${aws_db_instance.wordpress.address}:${var.rds_port}/${var.dashboard_database_name}"
          },
          {
            name  = "DJANGO_SECRET_FROM_SECRETS_MANAGER"
            value = "false"
          },
          {
            name  = "DJANGO_SECRET_KEY"
            value = random_password.rds_password.result
          },
          {
            name  = "DJANGO_ALLOWED_HOSTS"
            value = local.dashboard_backend_host != null ? "${local.dashboard_backend_host},*" : "*"
          },
          {
            name  = "CORS_ALLOWED_ORIGINS"
            value = local.dashboard_frontend_host != null ? "https://${local.dashboard_frontend_host}" : ""
          },
          {
            name  = "CSRF_TRUSTED_ORIGINS"
            value = local.dashboard_frontend_host != null ? "https://${local.dashboard_frontend_host}" : ""
          },
          {
            name  = "AWS_REGION"
            value = data.aws_region.current.name
          },
          {
            name  = "DJANGO_DEBUG"
            value = "false"
          },
          {
            name  = "DJANGO_SUPERUSER_EMAIL"
            value = "admin@admin.com"
          },
          {
            name  = "DJANGO_SUPERUSER_USERNAME"
            value = "admin"
          },
          {
            name  = "DJANGO_SUPERUSER_PASSWORD"
            value = "Admin!12345"
          },
          {
            name  = "AWS_WAF_WEB_ACL_ID"
            value = aws_wafv2_web_acl.main.id
          }
        ],
        var.dashboard_backend_extra_environment
      )
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.ecs.name
          "awslogs-region"        = data.aws_region.current.name
          "awslogs-stream-prefix" = "dashboard-backend"
        }
      }
      healthCheck = {
        command     = ["CMD-SHELL", "curl -f http://localhost:8000/api/v1/health/ || exit 1"]
        interval    = 30
        timeout     = 5
        retries     = 3
        startPeriod = 120
      }
    }
  ])

  tags = var.tags
}

resource "aws_ecs_task_definition" "dashboard_frontend" {
  family                   = "${var.name_prefix}-dashboard-frontend"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = var.dashboard_frontend_cpu
  memory                   = var.dashboard_frontend_memory
  execution_role_arn       = aws_iam_role.ecs_task_execution.arn
  task_role_arn            = aws_iam_role.ecs_task.arn

  container_definitions = jsonencode([
    {
      name      = "dashboard-frontend"
      image     = var.dashboard_frontend_image
      essential = true
      portMappings = [
        {
          containerPort = 80
          protocol      = "tcp"
        }
      ]
      environment = concat(
        [
          {
            name  = "API_BASE_PATH"
            value = "/"
          }
        ],
        var.dashboard_frontend_extra_environment
      )
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.ecs.name
          "awslogs-region"        = data.aws_region.current.name
          "awslogs-stream-prefix" = "dashboard-frontend"
        }
      }
      healthCheck = {
        command     = ["CMD-SHELL", "curl -f http://localhost:80/ || exit 1"]
        interval    = 30
        timeout     = 5
        retries     = 3
        startPeriod = 60
      }
    }
  ])

  tags = var.tags
}

resource "aws_ecs_service" "dashboard_backend" {
  name            = "${var.name_prefix}-dashboard-backend-service"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.dashboard_backend.arn
  desired_count   = var.dashboard_backend_desired_count
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = module.vpc.private_subnets
    security_groups  = [aws_security_group.ecs_tasks.id]
    assign_public_ip = false
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.dashboard_backend.arn
    container_name   = "dashboard-backend"
    container_port   = 8000
  }

  deployment_maximum_percent         = var.ecs_maximum_percent
  deployment_minimum_healthy_percent = var.ecs_minimum_healthy_percent

  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  enable_execute_command = var.enable_ecs_exec

  depends_on = [
    aws_lb_listener.http,
    aws_lb_listener.https,
    aws_lb_listener_rule.dashboard_backend,
  ]

  tags = var.tags
}

resource "aws_ecs_service" "dashboard_frontend" {
  name            = "${var.name_prefix}-dashboard-frontend-service"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.dashboard_frontend.arn
  desired_count   = var.dashboard_frontend_desired_count
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = module.vpc.private_subnets
    security_groups  = [aws_security_group.ecs_tasks.id]
    assign_public_ip = false
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.dashboard_frontend.arn
    container_name   = "dashboard-frontend"
    container_port   = 80
  }

  deployment_maximum_percent         = var.ecs_maximum_percent
  deployment_minimum_healthy_percent = var.ecs_minimum_healthy_percent

  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  enable_execute_command = var.enable_ecs_exec

  depends_on = [
    aws_lb_listener.http,
    aws_lb_listener.https,
    aws_lb_listener_rule.dashboard_frontend,
  ]

  tags = var.tags
}

resource "aws_lb_listener_rule" "dashboard_backend" {
  listener_arn = local.app_listener_arn
  priority     = 20

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.dashboard_backend.arn
  }

  dynamic "condition" {
    for_each = local.dashboard_backend_host != null ? [1] : []
    content {
      host_header {
        values = [local.dashboard_backend_host]
      }
    }
  }

  dynamic "condition" {
    for_each = local.dashboard_backend_host == null ? [1] : []
    content {
      path_pattern {
        values = ["/api/*"]
      }
    }
  }
}

resource "aws_lb_listener_rule" "dashboard_frontend" {
  listener_arn = local.app_listener_arn
  priority     = 30

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.dashboard_frontend.arn
  }

  dynamic "condition" {
    for_each = local.dashboard_frontend_host != null ? [1] : []
    content {
      host_header {
        values = [local.dashboard_frontend_host]
      }
    }
  }

  dynamic "condition" {
    for_each = local.dashboard_frontend_host == null ? [1] : []
    content {
      path_pattern {
        values = ["/dashboard*"]
      }
    }
  }
}

data "aws_region" "current" {}
