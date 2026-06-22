# =============================================================================
# SNS NOTIFICATIONS (Optional)
# =============================================================================

resource "aws_sns_topic" "notifications" {
  count = local.enable_notifications ? 1 : 0

  name = "${var.project_name}-notifications"
  tags = local.common_tags
}

resource "aws_sns_topic_subscription" "email" {
  count = local.enable_notifications ? 1 : 0

  topic_arn = aws_sns_topic.notifications[0].arn
  protocol  = "email"
  endpoint  = var.notification_email
}
