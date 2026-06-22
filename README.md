# AWS Resource Scheduler — Terraform Module

[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.5-623CE4?logo=terraform)](https://www.terraform.io)
[![AWS Provider](https://img.shields.io/badge/AWS_Provider-~%3E5.0-FF9900?logo=amazonaws)](https://registry.terraform.io/providers/hashicorp/aws/latest)

A fully serverless scheduling solution using **EventBridge Scheduler + SSM Automation** to start/stop non-production AWS resources on a cron schedule. Reduces costs by up to **70%** by shutting down resources outside business hours.

---

## Architecture

```
┌─────────────────────────┐       ┌────────────────────────────┐       ┌──────────────────┐
│  EventBridge Scheduler  │──────▶│  SSM Automation Runbooks   │──────▶│  AWS Resources   │
│  (cron + timezone)      │       │  (Python scripts per type) │       │  EC2/RDS/RS/EKS/ │
└─────────────────────────┘       └────────────────────────────┘       │  OpenSearch      │
         │                                   │                          └──────────────────┘
         │                                   ▼
         │                        ┌────────────────────────────┐
         │                        │  SNS Notifications         │
         │                        │  (optional email alerts)   │
         │                        └────────────────────────────┘
         ▼
  ┌─────────────────┐
  │  Retry Policy   │
  │  (2x, 1hr max)  │
  └─────────────────┘
```

## Supported Resources

| Service | Start Action | Stop Action | Targeting |
|---------|-------------|-------------|-----------|
| **EC2** | `StartInstances` | `StopInstances` | Tag-based (bulk) |
| **RDS** | `StartDBInstance` / `StartDBCluster` | `StopDBInstance` / `StopDBCluster` | Tag-based (bulk) |
| **Redshift** | `ResumeCluster` | `PauseCluster` | Tag-based (bulk) |
| **EKS** | Scale node group to desired size | Scale node group to 0 | Cluster + node group name |
| **OpenSearch** | Start domain | Stop domain | Domain name (engine ≥ 2.13) |

---

## Quick Start

```bash
git clone <repo-url>
cd terraform-resource-scheduler

# 1. Configure
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your values

# 2. Deploy
make init
make plan
make apply
```

## Prerequisites

- Terraform >= 1.5
- AWS CLI configured with credentials for the target account
- Resources tagged with `Schedule:office-hours` (or your custom tag key:value)
- For OpenSearch: domain must be running engine version >= 2.13

---

## Usage

### Full deployment (all services)

```hcl
module "resource_scheduler" {
  source = "./terraform-resource-scheduler"

  start_schedule_expression = "cron(0 7 ? * MON-FRI *)"
  stop_schedule_expression  = "cron(0 19 ? * MON-FRI *)"
  schedule_timezone         = "Africa/Johannesburg"

  schedule_tag_key   = "Schedule"
  schedule_tag_value = "office-hours"

  enable_ec2        = true
  enable_rds        = true
  enable_redshift   = true
  enable_eks        = true
  enable_opensearch = true

  eks_cluster_name    = "my-nonprod-cluster"
  eks_node_group_name = "my-nodegroup"

  opensearch_domain_name = "my-nonprod-domain"

  notification_email = "team@example.com"
  environment        = "non-prod"
  project_name       = "resource-scheduler"
}
```

### EC2 and RDS only

```hcl
module "resource_scheduler" {
  source = "./terraform-resource-scheduler"

  enable_ec2        = true
  enable_rds        = true
  enable_redshift   = false
  enable_eks        = false
  enable_opensearch = false

  environment = "dev"
}
```

---

## Inputs

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `start_schedule_expression` | `string` | `cron(0 7 ? * MON-FRI *)` | When to start resources |
| `stop_schedule_expression` | `string` | `cron(0 19 ? * MON-FRI *)` | When to stop resources |
| `schedule_timezone` | `string` | `Africa/Johannesburg` | IANA timezone |
| `schedule_tag_key` | `string` | `Schedule` | Tag key for targeting |
| `schedule_tag_value` | `string` | `office-hours` | Tag value for targeting |
| `override_tag_key` | `string` | `KeepRunning` | Tag to skip stop action |
| `enable_ec2` | `bool` | `true` | Deploy EC2 scheduling |
| `enable_rds` | `bool` | `true` | Deploy RDS scheduling |
| `enable_redshift` | `bool` | `true` | Deploy Redshift scheduling |
| `enable_eks` | `bool` | `true` | Deploy EKS scheduling |
| `enable_opensearch` | `bool` | `true` | Deploy OpenSearch scheduling |
| `eks_cluster_name` | `string` | `""` | EKS cluster name |
| `eks_node_group_name` | `string` | `""` | EKS node group name |
| `eks_desired_size_running` | `number` | `3` | Desired nodes when running |
| `eks_min_size_running` | `number` | `2` | Min nodes when running |
| `eks_max_size_running` | `number` | `5` | Max nodes when running |
| `eks_desired_size_stopped` | `number` | `0` | Desired nodes when stopped |
| `eks_min_size_stopped` | `number` | `0` | Min nodes when stopped |
| `opensearch_domain_name` | `string` | `""` | OpenSearch domain name |
| `notification_email` | `string` | `""` | Email for alerts (empty = disabled) |
| `enable_pre_shutdown_notification` | `bool` | `true` | Alert before shutdown |
| `pre_shutdown_minutes` | `number` | `15` | Minutes before stop to alert |
| `environment` | `string` | `non-prod` | Environment label |
| `project_name` | `string` | `resource-scheduler` | Name prefix for resources |

## Outputs

| Output | Description |
|--------|-------------|
| `schedule_group_name` | EventBridge Scheduler Group |
| `scheduler_role_arn` | IAM Role for Scheduler |
| `ssm_automation_role_arn` | IAM Role for SSM |
| `ec2_runbook_name` | EC2 SSM document name |
| `rds_runbook_name` | RDS SSM document name |
| `redshift_runbook_name` | Redshift SSM document name |
| `eks_runbook_name` | EKS SSM document name |
| `opensearch_runbook_name` | OpenSearch SSM document name |
| `notification_topic_arn` | SNS Topic ARN |
| `tagging_requirement` | Required tag key:value |
| `override_instructions` | How to exclude a resource |

---

## Tagging Resources

Tag your non-production resources to include them in scheduling:

```bash
# EC2
aws ec2 create-tags --resources i-0123456789abcdef0 \
  --tags Key=Schedule,Value=office-hours

# RDS
aws rds add-tags-to-resource \
  --resource-name arn:aws:rds:af-south-1:123456789012:db:mydb \
  --tags Key=Schedule,Value=office-hours

# Redshift
aws redshift create-tags \
  --resource-name arn:aws:redshift:af-south-1:123456789012:cluster:mycluster \
  --tags Key=Schedule,Value=office-hours
```

### Enforce tagging with AWS Config

```hcl
resource "aws_config_config_rule" "require_schedule_tag" {
  name = "require-schedule-tag-nonprod"
  source {
    owner             = "AWS"
    source_identifier = "REQUIRED_TAGS"
  }
  input_parameters = jsonencode({
    tag1Key   = "Schedule"
    tag1Value = "office-hours"
  })
}
```

---

## Override Mechanism

Prevent a resource from being stopped:

```bash
# Permanent override
aws ec2 create-tags --resources i-0123456789abcdef0 \
  --tags Key=KeepRunning,Value=true

# Remove override to resume scheduling
aws ec2 delete-tags --resources i-0123456789abcdef0 --tags Key=KeepRunning
```

---

## Cost Savings

| Schedule | Hours/Week | Savings |
|----------|-----------|---------|
| 24/7 (baseline) | 168h | 0% |
| Nights only (19:00–07:00) | 70h | ~58% |
| Nights + Weekends | 50h | ~70% |
| Nights + Weekends + Holidays | ~47h | ~72% |

*Based on on-demand pricing for 50 instances.*

---

## Troubleshooting

```bash
# View SSM automation execution history
aws ssm describe-automation-executions \
  --filters Key=DocumentNamePrefix,Values=resource-scheduler

# List schedules in the group
aws scheduler list-schedules \
  --group-name resource-scheduler-non-prod

# Check specific execution details
aws ssm get-automation-execution --automation-execution-id <execution-id>
```

---

## License

MIT
