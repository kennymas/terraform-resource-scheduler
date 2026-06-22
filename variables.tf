# =============================================================================
# SCHEDULE CONFIGURATION
# =============================================================================

variable "start_schedule_expression" {
  description = "Cron expression for START schedule (EventBridge Scheduler format). Default: 07:00 Mon-Fri."
  type        = string
  default     = "cron(0 7 ? * MON-FRI *)"

  validation {
    condition     = can(regex("^(cron|rate)\\(", var.start_schedule_expression))
    error_message = "Must be a valid cron() or rate() expression."
  }
}

variable "stop_schedule_expression" {
  description = "Cron expression for STOP schedule (EventBridge Scheduler format). Default: 19:00 Mon-Fri."
  type        = string
  default     = "cron(0 19 ? * MON-FRI *)"

  validation {
    condition     = can(regex("^(cron|rate)\\(", var.stop_schedule_expression))
    error_message = "Must be a valid cron() or rate() expression."
  }
}

variable "schedule_timezone" {
  description = "IANA timezone for schedule evaluation (e.g., Africa/Johannesburg, Europe/London)."
  type        = string
  default     = "Africa/Johannesburg"
}

# =============================================================================
# RESOURCE TARGETING
# =============================================================================

variable "schedule_tag_key" {
  description = "Tag key used to identify resources for scheduling."
  type        = string
  default     = "Schedule"
}

variable "schedule_tag_value" {
  description = "Tag value used to identify resources for scheduling."
  type        = string
  default     = "office-hours"
}

variable "override_tag_key" {
  description = "Tag key that overrides stop action (resource skipped if tag value is 'true')."
  type        = string
  default     = "KeepRunning"
}

# =============================================================================
# RESOURCE TYPE TOGGLES
# =============================================================================

variable "enable_ec2" {
  description = "Enable EC2 instance start/stop scheduling."
  type        = bool
  default     = true
}

variable "enable_rds" {
  description = "Enable RDS instance/cluster start/stop scheduling."
  type        = bool
  default     = true
}

variable "enable_redshift" {
  description = "Enable Redshift cluster pause/resume scheduling."
  type        = bool
  default     = true
}

variable "enable_eks" {
  description = "Enable EKS Node Group scale-down/scale-up scheduling."
  type        = bool
  default     = true
}

variable "enable_opensearch" {
  description = "Enable OpenSearch domain start/stop scheduling (requires engine >= 2.13)."
  type        = bool
  default     = true
}

# =============================================================================
# EKS CONFIGURATION
# =============================================================================

variable "eks_cluster_name" {
  description = "EKS Cluster name (required if enable_eks = true)."
  type        = string
  default     = ""
}

variable "eks_node_group_name" {
  description = "EKS Node Group name (required if enable_eks = true)."
  type        = string
  default     = ""
}

variable "eks_desired_size_running" {
  description = "Desired node count when running (start action)."
  type        = number
  default     = 3
}

variable "eks_min_size_running" {
  description = "Minimum node count when running (start action)."
  type        = number
  default     = 2
}

variable "eks_max_size_running" {
  description = "Maximum node count when running (start action)."
  type        = number
  default     = 5
}

variable "eks_desired_size_stopped" {
  description = "Desired node count when stopped (stop action). Set to 0 to fully scale down."
  type        = number
  default     = 0
}

variable "eks_min_size_stopped" {
  description = "Minimum node count when stopped (stop action)."
  type        = number
  default     = 0
}

# =============================================================================
# OPENSEARCH CONFIGURATION
# =============================================================================

variable "opensearch_domain_name" {
  description = "OpenSearch domain name (required if enable_opensearch = true)."
  type        = string
  default     = ""
}

# =============================================================================
# NOTIFICATIONS
# =============================================================================

variable "notification_email" {
  description = "Email address for schedule execution notifications. Leave empty to disable."
  type        = string
  default     = ""
}

variable "enable_pre_shutdown_notification" {
  description = "Send SNS notification before shutdown."
  type        = bool
  default     = true
}

variable "pre_shutdown_minutes" {
  description = "Minutes before shutdown to send notification (5-60)."
  type        = number
  default     = 15

  validation {
    condition     = var.pre_shutdown_minutes >= 5 && var.pre_shutdown_minutes <= 60
    error_message = "pre_shutdown_minutes must be between 5 and 60."
  }
}

# =============================================================================
# ENVIRONMENT
# =============================================================================

variable "environment" {
  description = "Environment label for tagging."
  type        = string
  default     = "non-prod"

  validation {
    condition     = contains(["dev", "test", "staging", "non-prod"], var.environment)
    error_message = "environment must be one of: dev, test, staging, non-prod."
  }
}

variable "project_name" {
  description = "Project name for resource naming and tagging."
  type        = string
  default     = "resource-scheduler"
}
