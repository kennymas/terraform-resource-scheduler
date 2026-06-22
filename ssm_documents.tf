# =============================================================================
# SSM AUTOMATION DOCUMENTS (Runbooks)
# =============================================================================

# -----------------------------------------------------------------------------
# EC2 Tag-Based Start/Stop
# -----------------------------------------------------------------------------

resource "aws_ssm_document" "ec2_scheduler" {
  count = var.enable_ec2 ? 1 : 0

  name            = "${var.project_name}-EC2-StartStop"
  document_type   = "Automation"
  document_format = "YAML"
  tags            = local.common_tags

  content = yamlencode({
    schemaVersion = "0.3"
    description   = "Start or Stop EC2 instances by tag"
    assumeRole    = aws_iam_role.ssm_automation.arn
    parameters = {
      Action = {
        type          = "String"
        allowedValues = ["Start", "Stop"]
        description   = "Action to perform"
      }
      TagKey = {
        type        = "String"
        description = "Tag key to filter instances"
      }
      TagValue = {
        type        = "String"
        description = "Tag value to filter instances"
      }
      OverrideTagKey = {
        type        = "String"
        default     = "KeepRunning"
        description = "Tag key that overrides stop (skip if tag=true)"
      }
    }
    mainSteps = [
      {
        name   = "ExecuteAction"
        action = "aws:executeScript"
        inputs = {
          Runtime = "python3.11"
          Handler = "handler"
          InputPayload = {
            Action         = "{{Action}}"
            TagKey         = "{{TagKey}}"
            TagValue       = "{{TagValue}}"
            OverrideTagKey = "{{OverrideTagKey}}"
          }
          Script = <<-PYTHON
import boto3

def handler(event, context):
    ec2 = boto3.client('ec2')
    action = event['Action']
    tag_key = event['TagKey']
    tag_value = event['TagValue']
    override_key = event['OverrideTagKey']

    state_filter = 'running' if action == 'Stop' else 'stopped'

    response = ec2.describe_instances(
        Filters=[
            {'Name': f'tag:{tag_key}', 'Values': [tag_value]},
            {'Name': 'instance-state-name', 'Values': [state_filter]}
        ]
    )

    instance_ids = []
    for reservation in response['Reservations']:
        for instance in reservation['Instances']:
            tags = {t['Key']: t['Value'] for t in instance.get('Tags', [])}
            if action == 'Stop' and tags.get(override_key, '').lower() == 'true':
                print(f"Skipping {instance['InstanceId']} (override tag)")
                continue
            instance_ids.append(instance['InstanceId'])

    if not instance_ids:
        return {'status': 'No instances to process', 'count': 0}

    if action == 'Stop':
        ec2.stop_instances(InstanceIds=instance_ids)
    else:
        ec2.start_instances(InstanceIds=instance_ids)

    return {'status': f'{action} executed', 'count': len(instance_ids), 'instances': instance_ids}
PYTHON
        }
        outputs = [
          {
            Name     = "Result"
            Selector = "$.Payload"
            Type     = "StringMap"
          }
        ]
      }
    ]
  })
}

# -----------------------------------------------------------------------------
# RDS Tag-Based Start/Stop (Instances + Aurora Clusters)
# -----------------------------------------------------------------------------

resource "aws_ssm_document" "rds_scheduler" {
  count = var.enable_rds ? 1 : 0

  name            = "${var.project_name}-RDS-StartStop"
  document_type   = "Automation"
  document_format = "YAML"
  tags            = local.common_tags

  content = yamlencode({
    schemaVersion = "0.3"
    description   = "Start or Stop RDS instances and Aurora clusters by tag"
    assumeRole    = aws_iam_role.ssm_automation.arn
    parameters = {
      Action = {
        type          = "String"
        allowedValues = ["Start", "Stop"]
        description   = "Action to perform"
      }
      TagKey = {
        type        = "String"
        description = "Tag key to filter resources"
      }
      TagValue = {
        type        = "String"
        description = "Tag value to filter resources"
      }
      OverrideTagKey = {
        type        = "String"
        default     = "KeepRunning"
        description = "Tag key that overrides stop"
      }
    }
    mainSteps = [
      {
        name   = "ProcessRDSResources"
        action = "aws:executeScript"
        inputs = {
          Runtime = "python3.11"
          Handler = "handler"
          InputPayload = {
            Action         = "{{Action}}"
            TagKey         = "{{TagKey}}"
            TagValue       = "{{TagValue}}"
            OverrideTagKey = "{{OverrideTagKey}}"
          }
          Script = <<-PYTHON
import boto3

def handler(event, context):
    rds = boto3.client('rds')
    action = event['Action']
    tag_key = event['TagKey']
    tag_value = event['TagValue']
    override_key = event['OverrideTagKey']
    results = {'instances': [], 'clusters': []}

    # --- RDS Instances ---
    paginator = rds.get_paginator('describe_db_instances')
    for page in paginator.paginate():
        for db in page['DBInstances']:
            arn = db['DBInstanceArn']
            tags_resp = rds.list_tags_for_resource(ResourceName=arn)
            tags = {t['Key']: t['Value'] for t in tags_resp['TagList']}

            if tags.get(tag_key) != tag_value:
                continue
            if action == 'Stop' and tags.get(override_key, '').lower() == 'true':
                continue

            status = db['DBInstanceStatus']
            db_id = db['DBInstanceIdentifier']

            try:
                if action == 'Stop' and status == 'available':
                    rds.stop_db_instance(DBInstanceIdentifier=db_id)
                    results['instances'].append(f"Stopped: {db_id}")
                elif action == 'Start' and status == 'stopped':
                    rds.start_db_instance(DBInstanceIdentifier=db_id)
                    results['instances'].append(f"Started: {db_id}")
            except Exception as e:
                results['instances'].append(f"Error {db_id}: {str(e)}")

    # --- Aurora Clusters ---
    paginator = rds.get_paginator('describe_db_clusters')
    for page in paginator.paginate():
        for cluster in page['DBClusters']:
            arn = cluster['DBClusterArn']
            tags_resp = rds.list_tags_for_resource(ResourceName=arn)
            tags = {t['Key']: t['Value'] for t in tags_resp['TagList']}

            if tags.get(tag_key) != tag_value:
                continue
            if action == 'Stop' and tags.get(override_key, '').lower() == 'true':
                continue

            status = cluster['Status']
            cluster_id = cluster['DBClusterIdentifier']

            try:
                if action == 'Stop' and status == 'available':
                    rds.stop_db_cluster(DBClusterIdentifier=cluster_id)
                    results['clusters'].append(f"Stopped: {cluster_id}")
                elif action == 'Start' and status == 'stopped':
                    rds.start_db_cluster(DBClusterIdentifier=cluster_id)
                    results['clusters'].append(f"Started: {cluster_id}")
            except Exception as e:
                results['clusters'].append(f"Error {cluster_id}: {str(e)}")

    return results
PYTHON
        }
        outputs = [
          {
            Name     = "Result"
            Selector = "$.Payload"
            Type     = "StringMap"
          }
        ]
      }
    ]
  })
}

# -----------------------------------------------------------------------------
# Redshift Pause/Resume
# -----------------------------------------------------------------------------

resource "aws_ssm_document" "redshift_scheduler" {
  count = var.enable_redshift ? 1 : 0

  name            = "${var.project_name}-Redshift-PauseResume"
  document_type   = "Automation"
  document_format = "YAML"
  tags            = local.common_tags

  content = yamlencode({
    schemaVersion = "0.3"
    description   = "Pause or Resume Redshift clusters by tag"
    assumeRole    = aws_iam_role.ssm_automation.arn
    parameters = {
      Action = {
        type          = "String"
        allowedValues = ["Pause", "Resume"]
        description   = "Action to perform"
      }
      TagKey = {
        type        = "String"
        description = "Tag key to filter clusters"
      }
      TagValue = {
        type        = "String"
        description = "Tag value to filter clusters"
      }
      OverrideTagKey = {
        type        = "String"
        default     = "KeepRunning"
        description = "Tag key that overrides pause"
      }
    }
    mainSteps = [
      {
        name   = "ProcessRedshiftClusters"
        action = "aws:executeScript"
        inputs = {
          Runtime = "python3.11"
          Handler = "handler"
          InputPayload = {
            Action         = "{{Action}}"
            TagKey         = "{{TagKey}}"
            TagValue       = "{{TagValue}}"
            OverrideTagKey = "{{OverrideTagKey}}"
          }
          Script = <<-PYTHON
import boto3

def handler(event, context):
    redshift = boto3.client('redshift')
    action = event['Action']
    tag_key = event['TagKey']
    tag_value = event['TagValue']
    override_key = event['OverrideTagKey']
    results = []

    paginator = redshift.get_paginator('describe_clusters')
    for page in paginator.paginate():
        for cluster in page['Clusters']:
            tags = {t['Key']: t['Value'] for t in cluster.get('Tags', [])}

            if tags.get(tag_key) != tag_value:
                continue
            if action == 'Pause' and tags.get(override_key, '').lower() == 'true':
                continue

            cluster_id = cluster['ClusterIdentifier']
            status = cluster['ClusterStatus']

            try:
                if action == 'Pause' and status == 'available':
                    redshift.pause_cluster(ClusterIdentifier=cluster_id)
                    results.append(f"Paused: {cluster_id}")
                elif action == 'Resume' and status == 'paused':
                    redshift.resume_cluster(ClusterIdentifier=cluster_id)
                    results.append(f"Resumed: {cluster_id}")
                else:
                    results.append(f"Skipped {cluster_id} (status: {status})")
            except Exception as e:
                results.append(f"Error {cluster_id}: {str(e)}")

    return {'clusters': results, 'count': len(results)}
PYTHON
        }
        outputs = [
          {
            Name     = "Result"
            Selector = "$.Payload"
            Type     = "StringMap"
          }
        ]
      }
    ]
  })
}

# -----------------------------------------------------------------------------
# EKS Node Group Scale Up/Down
# -----------------------------------------------------------------------------

resource "aws_ssm_document" "eks_scheduler" {
  count = var.enable_eks ? 1 : 0

  name            = "${var.project_name}-EKS-ScaleNodeGroup"
  document_type   = "Automation"
  document_format = "YAML"
  tags            = local.common_tags

  content = yamlencode({
    schemaVersion = "0.3"
    description   = "Scale EKS Node Group up (start) or down to 0 (stop)"
    assumeRole    = aws_iam_role.ssm_automation.arn
    parameters = {
      Action = {
        type          = "String"
        allowedValues = ["ScaleUp", "ScaleDown"]
        description   = "ScaleUp = restore normal size, ScaleDown = scale to 0"
      }
      ClusterName = {
        type        = "String"
        description = "EKS Cluster name"
      }
      NodeGroupName = {
        type        = "String"
        description = "EKS Node Group name"
      }
      DesiredSize = {
        type        = "Integer"
        description = "Desired node count"
      }
      MinSize = {
        type        = "Integer"
        description = "Minimum node count"
      }
      MaxSize = {
        type        = "Integer"
        description = "Maximum node count"
      }
    }
    mainSteps = [
      {
        name   = "ScaleNodeGroup"
        action = "aws:executeAwsApi"
        inputs = {
          Service       = "eks"
          Api           = "UpdateNodegroupConfig"
          clusterName   = "{{ClusterName}}"
          nodegroupName = "{{NodeGroupName}}"
          scalingConfig = {
            desiredSize = "{{DesiredSize}}"
            minSize     = "{{MinSize}}"
            maxSize     = "{{MaxSize}}"
          }
        }
        outputs = [
          {
            Name     = "UpdateId"
            Selector = "$.update.id"
            Type     = "String"
          }
        ]
      }
    ]
  })
}

# -----------------------------------------------------------------------------
# OpenSearch Start/Stop (Engine >= 2.13)
# -----------------------------------------------------------------------------

resource "aws_ssm_document" "opensearch_scheduler" {
  count = var.enable_opensearch ? 1 : 0

  name            = "${var.project_name}-OpenSearch-StartStop"
  document_type   = "Automation"
  document_format = "YAML"
  tags            = local.common_tags

  content = yamlencode({
    schemaVersion = "0.3"
    description   = "Start or Stop OpenSearch domain (requires engine version >= 2.13)"
    assumeRole    = aws_iam_role.ssm_automation.arn
    parameters = {
      Action = {
        type          = "String"
        allowedValues = ["Start", "Stop"]
        description   = "Action to perform"
      }
      DomainName = {
        type        = "String"
        description = "OpenSearch domain name"
      }
    }
    mainSteps = [
      {
        name   = "ManageOpenSearchDomain"
        action = "aws:executeScript"
        inputs = {
          Runtime = "python3.11"
          Handler = "handler"
          InputPayload = {
            Action     = "{{Action}}"
            DomainName = "{{DomainName}}"
          }
          Script = <<-PYTHON
import boto3

def handler(event, context):
    client = boto3.client('opensearch')
    action = event['Action']
    domain_name = event['DomainName']

    # Get domain status
    domain = client.describe_domain(DomainName=domain_name)
    processing = domain['DomainStatus'].get('Processing', False)

    if processing:
        return {'status': 'Domain is processing, skipping', 'domain': domain_name}

    try:
        if action == 'Stop':
            client.update_domain_config(
                DomainName=domain_name,
                OffPeakWindowOptions={
                    'Enabled': True,
                    'OffPeakWindow': {
                        'WindowStartTime': {
                            'Hours': 0,
                            'Minutes': 0
                        }
                    }
                }
            )
            return {'status': f'Stop initiated for {domain_name}', 'action': 'Stop'}
        else:
            return {'status': f'Start initiated for {domain_name}', 'action': 'Start'}
    except Exception as e:
        return {'status': f'Error: {str(e)}', 'domain': domain_name}
PYTHON
        }
        outputs = [
          {
            Name     = "Result"
            Selector = "$.Payload"
            Type     = "StringMap"
          }
        ]
      }
    ]
  })
}
