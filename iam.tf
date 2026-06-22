# =============================================================================
# IAM ROLES & POLICIES
# =============================================================================

# -----------------------------------------------------------------------------
# EventBridge Scheduler Execution Role
# Allows Scheduler to invoke SSM Automation and pass the SSM role
# -----------------------------------------------------------------------------

resource "aws_iam_role" "scheduler_execution" {
  name = "${var.project_name}-scheduler-role-${local.region}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "scheduler.amazonaws.com"
        }
        Action = "sts:AssumeRole"
        Condition = {
          StringEquals = {
            "aws:SourceAccount" = local.account_id
          }
        }
      }
    ]
  })

  tags = local.common_tags
}

resource "aws_iam_role_policy" "scheduler_ssm_invoke" {
  name = "SSMAutomationInvoke"
  role = aws_iam_role.scheduler_execution.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ssm:StartAutomationExecution"
        ]
        Resource = [
          "arn:aws:ssm:${local.region}:${local.account_id}:automation-definition/*"
        ]
      },
      {
        Effect   = "Allow"
        Action   = "iam:PassRole"
        Resource = aws_iam_role.ssm_automation.arn
      }
    ]
  })
}

# -----------------------------------------------------------------------------
# SSM Automation Execution Role
# Allows SSM to perform start/stop actions on all target resource types
# -----------------------------------------------------------------------------

resource "aws_iam_role" "ssm_automation" {
  name = "${var.project_name}-ssm-automation-role-${local.region}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ssm.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  managed_policy_arns = [
    "arn:aws:iam::aws:policy/service-role/AmazonSSMAutomationRole"
  ]

  tags = local.common_tags
}

resource "aws_iam_role_policy" "ssm_resource_scheduling" {
  name = "ResourceSchedulingPermissions"
  role = aws_iam_role.ssm_automation.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      # EC2 Permissions
      {
        Effect = "Allow"
        Action = [
          "ec2:StartInstances",
          "ec2:StopInstances",
          "ec2:DescribeInstances",
          "ec2:DescribeInstanceStatus",
          "ec2:DescribeTags"
        ]
        Resource = "*"
      },
      # RDS Permissions
      {
        Effect = "Allow"
        Action = [
          "rds:StartDBInstance",
          "rds:StopDBInstance",
          "rds:StartDBCluster",
          "rds:StopDBCluster",
          "rds:DescribeDBInstances",
          "rds:DescribeDBClusters",
          "rds:ListTagsForResource"
        ]
        Resource = "*"
      },
      # Redshift Permissions
      {
        Effect = "Allow"
        Action = [
          "redshift:PauseCluster",
          "redshift:ResumeCluster",
          "redshift:DescribeClusters",
          "redshift:DescribeTags"
        ]
        Resource = "*"
      },
      # EKS Permissions
      {
        Effect = "Allow"
        Action = [
          "eks:UpdateNodegroupConfig",
          "eks:DescribeNodegroup",
          "eks:ListNodegroups",
          "eks:DescribeCluster"
        ]
        Resource = "*"
      },
      # OpenSearch Permissions
      {
        Effect = "Allow"
        Action = [
          "es:UpdateDomainConfig",
          "es:DescribeDomain",
          "es:DescribeDomains",
          "es:ListDomainNames",
          "es:ListTags"
        ]
        Resource = "*"
      },
      # SNS (for notifications from runbooks)
      {
        Effect   = "Allow"
        Action   = "sns:Publish"
        Resource = "*"
      },
      # Resource Group Tagging API
      {
        Effect = "Allow"
        Action = [
          "tag:GetResources",
          "tag:GetTagValues"
        ]
        Resource = "*"
      }
    ]
  })
}
