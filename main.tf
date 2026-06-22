# =============================================================================
# AWS Resource Scheduling Solution
# EventBridge Scheduler + SSM Automation
# Supports: EC2, RDS, Redshift, EKS Node Groups, OpenSearch
# =============================================================================

provider "aws" {
  # Configure via environment variables or tfvars
}

data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

locals {
  account_id = data.aws_caller_identity.current.account_id
  region     = data.aws_region.current.name

  common_tags = {
    Project      = var.project_name
    Environment  = var.environment
    "Managed-By" = "terraform-scheduler"
  }

  # Notification condition
  enable_notifications = var.notification_email != ""
}

# =============================================================================
# SCHEDULE GROUP
# =============================================================================

resource "aws_scheduler_schedule_group" "this" {
  name = "${var.project_name}-${var.environment}"
  tags = local.common_tags
}
