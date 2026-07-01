# =============================================================================
# EVENTBRIDGE SCHEDULER SCHEDULES
# =============================================================================

# -----------------------------------------------------------------------------
# EC2 Schedules
# -----------------------------------------------------------------------------

resource "aws_scheduler_schedule" "ec2_start" {
  count = var.enable_ec2 ? 1 : 0

  name                         = "${var.project_name}-ec2-start"
  group_name                   = aws_scheduler_schedule_group.this.name
  description                  = "Start EC2 instances on schedule"
  schedule_expression          = var.start_schedule_expression
  schedule_expression_timezone = var.schedule_timezone
  state                        = "ENABLED"

  flexible_time_window {
    mode = "OFF"
  }

  target {
    arn      = "arn:aws:scheduler:::aws-sdk:ssm:startAutomationExecution"
    role_arn = aws_iam_role.scheduler_execution.arn

    input = jsonencode({
      DocumentName = aws_ssm_document.ec2_scheduler[0].name
      Parameters = {
        Action         = ["Start"]
        TagKey         = [var.schedule_tag_key]
        TagValue       = [var.schedule_tag_value]
        OverrideTagKey = [var.override_tag_key]
      }
    })

    retry_policy {
      maximum_retry_attempts       = 2
      maximum_event_age_in_seconds = 3600
    }
  }
}

resource "aws_scheduler_schedule" "ec2_stop" {
  count = var.enable_ec2 ? 1 : 0

  name                         = "${var.project_name}-ec2-stop"
  group_name                   = aws_scheduler_schedule_group.this.name
  description                  = "Stop EC2 instances on schedule"
  schedule_expression          = var.stop_schedule_expression
  schedule_expression_timezone = var.schedule_timezone
  state                        = "ENABLED"

  flexible_time_window {
    mode = "OFF"
  }

  target {
    arn      = "arn:aws:scheduler:::aws-sdk:ssm:startAutomationExecution"
    role_arn = aws_iam_role.scheduler_execution.arn

    input = jsonencode({
      DocumentName = aws_ssm_document.ec2_scheduler[0].name
      Parameters = {
        Action         = ["Stop"]
        TagKey         = [var.schedule_tag_key]
        TagValue       = [var.schedule_tag_value]
        OverrideTagKey = [var.override_tag_key]
      }
    })

    retry_policy {
      maximum_retry_attempts       = 2
      maximum_event_age_in_seconds = 3600
    }
  }
}

# -----------------------------------------------------------------------------
# RDS Schedules
# -----------------------------------------------------------------------------

resource "aws_scheduler_schedule" "rds_start" {
  count = var.enable_rds ? 1 : 0

  name                         = "${var.project_name}-rds-start"
  group_name                   = aws_scheduler_schedule_group.this.name
  description                  = "Start RDS instances/clusters on schedule"
  schedule_expression          = var.start_schedule_expression
  schedule_expression_timezone = var.schedule_timezone
  state                        = "ENABLED"

  flexible_time_window {
    mode = "OFF"
  }

  target {
    arn      = "arn:aws:scheduler:::aws-sdk:ssm:startAutomationExecution"
    role_arn = aws_iam_role.scheduler_execution.arn

    input = jsonencode({
      DocumentName = aws_ssm_document.rds_scheduler[0].name
      Parameters = {
        Action         = ["Start"]
        TagKey         = [var.schedule_tag_key]
        TagValue       = [var.schedule_tag_value]
        OverrideTagKey = [var.override_tag_key]
      }
    })

    retry_policy {
      maximum_retry_attempts       = 2
      maximum_event_age_in_seconds = 3600
    }
  }
}

resource "aws_scheduler_schedule" "rds_stop" {
  count = var.enable_rds ? 1 : 0

  name                         = "${var.project_name}-rds-stop"
  group_name                   = aws_scheduler_schedule_group.this.name
  description                  = "Stop RDS instances/clusters on schedule"
  schedule_expression          = var.stop_schedule_expression
  schedule_expression_timezone = var.schedule_timezone
  state                        = "ENABLED"

  flexible_time_window {
    mode = "OFF"
  }

  target {
    arn      = "arn:aws:scheduler:::aws-sdk:ssm:startAutomationExecution"
    role_arn = aws_iam_role.scheduler_execution.arn

    input = jsonencode({
      DocumentName = aws_ssm_document.rds_scheduler[0].name
      Parameters = {
        Action         = ["Stop"]
        TagKey         = [var.schedule_tag_key]
        TagValue       = [var.schedule_tag_value]
        OverrideTagKey = [var.override_tag_key]
      }
    })

    retry_policy {
      maximum_retry_attempts       = 2
      maximum_event_age_in_seconds = 3600
    }
  }
}

# -----------------------------------------------------------------------------
# Redshift Schedules
# -----------------------------------------------------------------------------

resource "aws_scheduler_schedule" "redshift_resume" {
  count = var.enable_redshift ? 1 : 0

  name                         = "${var.project_name}-redshift-resume"
  group_name                   = aws_scheduler_schedule_group.this.name
  description                  = "Resume Redshift clusters on schedule"
  schedule_expression          = var.start_schedule_expression
  schedule_expression_timezone = var.schedule_timezone
  state                        = "ENABLED"

  flexible_time_window {
    mode = "OFF"
  }

  target {
    arn      = "arn:aws:scheduler:::aws-sdk:ssm:startAutomationExecution"
    role_arn = aws_iam_role.scheduler_execution.arn

    input = jsonencode({
      DocumentName = aws_ssm_document.redshift_scheduler[0].name
      Parameters = {
        Action         = ["Resume"]
        TagKey         = [var.schedule_tag_key]
        TagValue       = [var.schedule_tag_value]
        OverrideTagKey = [var.override_tag_key]
      }
    })

    retry_policy {
      maximum_retry_attempts       = 2
      maximum_event_age_in_seconds = 3600
    }
  }
}

resource "aws_scheduler_schedule" "redshift_pause" {
  count = var.enable_redshift ? 1 : 0

  name                         = "${var.project_name}-redshift-pause"
  group_name                   = aws_scheduler_schedule_group.this.name
  description                  = "Pause Redshift clusters on schedule"
  schedule_expression          = var.stop_schedule_expression
  schedule_expression_timezone = var.schedule_timezone
  state                        = "ENABLED"

  flexible_time_window {
    mode = "OFF"
  }

  target {
    arn      = "arn:aws:scheduler:::aws-sdk:ssm:startAutomationExecution"
    role_arn = aws_iam_role.scheduler_execution.arn

    input = jsonencode({
      DocumentName = aws_ssm_document.redshift_scheduler[0].name
      Parameters = {
        Action         = ["Pause"]
        TagKey         = [var.schedule_tag_key]
        TagValue       = [var.schedule_tag_value]
        OverrideTagKey = [var.override_tag_key]
      }
    })

    retry_policy {
      maximum_retry_attempts       = 2
      maximum_event_age_in_seconds = 3600
    }
  }
}

# -----------------------------------------------------------------------------
# EKS Schedules
# -----------------------------------------------------------------------------

resource "aws_scheduler_schedule" "eks_scale_up" {
  count = var.enable_eks ? 1 : 0

  name                         = "${var.project_name}-eks-scaleup"
  group_name                   = aws_scheduler_schedule_group.this.name
  description                  = "Scale up EKS Node Group on schedule"
  schedule_expression          = var.start_schedule_expression
  schedule_expression_timezone = var.schedule_timezone
  state                        = "ENABLED"

  flexible_time_window {
    mode = "OFF"
  }

  target {
    arn      = "arn:aws:scheduler:::aws-sdk:ssm:startAutomationExecution"
    role_arn = aws_iam_role.scheduler_execution.arn

    input = jsonencode({
      DocumentName = aws_ssm_document.eks_scheduler[0].name
      Parameters = {
        Action        = ["ScaleUp"]
        ClusterName   = [var.eks_cluster_name]
        NodeGroupName = [var.eks_node_group_name]
        DesiredSize   = [var.eks_desired_size_running]
        MinSize       = [var.eks_min_size_running]
        MaxSize       = [var.eks_max_size_running]
      }
    })

    retry_policy {
      maximum_retry_attempts       = 2
      maximum_event_age_in_seconds = 3600
    }
  }
}

resource "aws_scheduler_schedule" "eks_scale_down" {
  count = var.enable_eks ? 1 : 0

  name                         = "${var.project_name}-eks-scaledown"
  group_name                   = aws_scheduler_schedule_group.this.name
  description                  = "Scale down EKS Node Group on schedule"
  schedule_expression          = var.stop_schedule_expression
  schedule_expression_timezone = var.schedule_timezone
  state                        = "ENABLED"

  flexible_time_window {
    mode = "OFF"
  }

  target {
    arn      = "arn:aws:scheduler:::aws-sdk:ssm:startAutomationExecution"
    role_arn = aws_iam_role.scheduler_execution.arn

    input = jsonencode({
      DocumentName = aws_ssm_document.eks_scheduler[0].name
      Parameters = {
        Action        = ["ScaleDown"]
        ClusterName   = [var.eks_cluster_name]
        NodeGroupName = [var.eks_node_group_name]
        DesiredSize   = [var.eks_desired_size_stopped]
        MinSize       = [var.eks_min_size_stopped]
        MaxSize       = [var.eks_max_size_running]
      }
    })

    retry_policy {
      maximum_retry_attempts       = 2
      maximum_event_age_in_seconds = 3600
    }
  }
}

# -----------------------------------------------------------------------------
# OpenSearch Schedules
# -----------------------------------------------------------------------------

resource "aws_scheduler_schedule" "opensearch_start" {
  count = var.enable_opensearch ? 1 : 0

  name                         = "${var.project_name}-opensearch-start"
  group_name                   = aws_scheduler_schedule_group.this.name
  description                  = "Start OpenSearch domain on schedule"
  schedule_expression          = var.start_schedule_expression
  schedule_expression_timezone = var.schedule_timezone
  state                        = "ENABLED"

  flexible_time_window {
    mode = "OFF"
  }

  target {
    arn      = "arn:aws:scheduler:::aws-sdk:ssm:startAutomationExecution"
    role_arn = aws_iam_role.scheduler_execution.arn

    input = jsonencode({
      DocumentName = aws_ssm_document.opensearch_scheduler[0].name
      Parameters = {
        Action     = ["Start"]
        DomainName = [var.opensearch_domain_name]
      }
    })

    retry_policy {
      maximum_retry_attempts       = 2
      maximum_event_age_in_seconds = 3600
    }
  }
}

resource "aws_scheduler_schedule" "opensearch_stop" {
  count = var.enable_opensearch ? 1 : 0

  name                         = "${var.project_name}-opensearch-stop"
  group_name                   = aws_scheduler_schedule_group.this.name
  description                  = "Stop OpenSearch domain on schedule"
  schedule_expression          = var.stop_schedule_expression
  schedule_expression_timezone = var.schedule_timezone
  state                        = "ENABLED"

  flexible_time_window {
    mode = "OFF"
  }

  target {
    arn      = "arn:aws:scheduler:::aws-sdk:ssm:startAutomationExecution"
    role_arn = aws_iam_role.scheduler_execution.arn

    input = jsonencode({
      DocumentName = aws_ssm_document.opensearch_scheduler[0].name
      Parameters = {
        Action     = ["Stop"]
        DomainName = [var.opensearch_domain_name]
      }
    })

    retry_policy {
      maximum_retry_attempts       = 2
      maximum_event_age_in_seconds = 3600
    }
  }
}
