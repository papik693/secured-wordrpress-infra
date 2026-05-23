# IAM policy for the security dashboard backend ECS task role.
# Grants permissions needed by the Django backend to query AWS services
# for the security dashboard functionality.

resource "aws_iam_role_policy" "dashboard_backend" {
  name = "${var.name_prefix}-dashboard-backend-policy"
  role = aws_iam_role.ecs_task.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "EC2DescribeSecurityGroups"
        Effect = "Allow"
        Action = [
          "ec2:DescribeSecurityGroups"
        ]
        Resource = "*"
      },
      {
        Sid    = "STSGetCallerIdentity"
        Effect = "Allow"
        Action = [
          "sts:GetCallerIdentity"
        ]
        Resource = "*"
      },
      {
        Sid    = "SecretsManagerGetSecret"
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue"
        ]
        Resource = "arn:aws:secretsmanager:${data.aws_region.this.name}:${data.aws_caller_identity.current.account_id}:secret:*"
      },
      {
        Sid    = "WAFv2ReadAccess"
        Effect = "Allow"
        Action = [
          "wafv2:GetWebACL",
          "wafv2:ListWebACLs",
          "wafv2:GetRuleGroup"
        ]
        Resource = [
          "arn:aws:wafv2:${data.aws_region.this.name}:${data.aws_caller_identity.current.account_id}:regional/*"
        ]
      },
      {
        Sid    = "CloudWatchLogsReadAccess"
        Effect = "Allow"
        Action = [
          "logs:FilterLogEvents",
          "logs:GetLogEvents",
          "logs:StartQuery",
          "logs:GetQueryResults",
          "logs:StopQuery"
        ]
        Resource = [
          "arn:aws:logs:${data.aws_region.this.name}:${data.aws_caller_identity.current.account_id}:log-group:*"
        ]
      },
      {
        Sid    = "CloudTrailLookupEvents"
        Effect = "Allow"
        Action = [
          "cloudtrail:LookupEvents"
        ]
        Resource = "*"
      },
      {
        Sid    = "BedrockInvokeModel"
        Effect = "Allow"
        Action = [
          "bedrock:InvokeModel",
          "bedrock:Converse"
        ]
        Resource = "*"
      },
      {
        Sid    = "GuardDutyReadAccess"
        Effect = "Allow"
        Action = [
          "guardduty:ListFindings",
          "guardduty:GetFindings",
          "guardduty:ListDetectors"
        ]
        Resource = [
          "arn:aws:guardduty:${data.aws_region.this.name}:${data.aws_caller_identity.current.account_id}:detector/*"
        ]
      }
    ]
  })
}
