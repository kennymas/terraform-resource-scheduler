# =============================================================================
# OUTPUTS
# =============================================================================

output "schedule_group_name" {
  description = "EventBridge Scheduler Group name"
  value       = aws_scheduler_schedule_group.this.name
}

output "scheduler_role_arn" {
  description = "IAM Role ARN for EventBridge Scheduler"
  value       = aws_iam_role.scheduler_execution.arn
}

output "ssm_automation_role_arn" {
  description = "IAM Role ARN for SSM Automation execution"
  value       = aws_iam_role.ssm_automation.arn
}

output "ec2_runbook_name" {
  description = "SSM Automation document name for EC2 scheduling"
  value       = var.enable_ec2 ? aws_ssm_document.ec2_scheduler[0].name : null
}

output "rds_runbook_name" {
  description = "SSM Automation document name for RDS scheduling"
  value       = var.enable_rds ? aws_ssm_document.rds_scheduler[0].name : null
}

output "redshift_runbook_name" {
  description = "SSM Automation document name for Redshift scheduling"
  value       = var.enable_redshift ? aws_ssm_document.redshift_scheduler[0].name : null
}

output "eks_runbook_name" {
  description = "SSM Automation document name for EKS scheduling"
  value       = var.enable_eks ? aws_ssm_document.eks_scheduler[0].name : null
}

output "opensearch_runbook_name" {
  description = "SSM Automation document name for OpenSearch scheduling"
  value       = var.enable_opensearch ? aws_ssm_document.opensearch_scheduler[0].name : null
}

output "notification_topic_arn" {
  description = "SNS Topic ARN for schedule notifications (empty if disabled)"
  value       = local.enable_notifications ? aws_sns_topic.notifications[0].arn : null
}

output "tagging_requirement" {
  description = "Tag your resources with this key:value to include them in scheduling"
  value       = "${var.schedule_tag_key}:${var.schedule_tag_value}"
}

output "override_instructions" {
  description = "How to exclude a resource from stop actions"
  value       = "Add tag '${var.override_tag_key}=true' to any resource to skip stop/pause actions"
}
