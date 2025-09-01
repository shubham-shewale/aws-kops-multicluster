# CloudWatch Monitoring and Alerting for kOps Clusters

# CloudWatch Log Groups
resource "aws_cloudwatch_log_group" "kops_cluster_a" {
  name              = "/aws/kops/${var.cluster_a_name}"
  retention_in_days = var.log_retention_days

  tags = {
    Name        = "kops-cluster-a-logs"
    Environment = var.environment
    Project     = "kops-multicluster"
    Cluster     = "cluster-a"
    ManagedBy   = "terraform"
  }
}

resource "aws_cloudwatch_log_group" "kops_cluster_b" {
  name              = "/aws/kops/${var.cluster_b_name}"
  retention_in_days = var.log_retention_days

  tags = {
    Name        = "kops-cluster-b-logs"
    Environment = var.environment
    Project     = "kops-multicluster"
    Cluster     = "cluster-b"
    ManagedBy   = "terraform"
  }
}

# CloudWatch Alarms for Cluster A
resource "aws_cloudwatch_metric_alarm" "cluster_a_cpu_utilization" {
  alarm_name          = "${var.cluster_a_name}-high-cpu"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = "300"
  statistic           = "Average"
  threshold           = var.cpu_threshold
  alarm_description   = "This metric monitors EC2 CPU utilization for cluster A"

  dimensions = {
    AutoScalingGroupName = "${var.cluster_a_name}-node"
  }

  alarm_actions = [aws_sns_topic.kops_alerts.arn]

  tags = {
    Name        = "${var.cluster_a_name}-cpu-alarm"
    Environment = var.environment
    Project     = "kops-multicluster"
    Cluster     = "cluster-a"
  }
}

resource "aws_cloudwatch_metric_alarm" "cluster_a_memory_utilization" {
  alarm_name          = "${var.cluster_a_name}-high-memory"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "mem_used_percent"
  namespace           = "CWAgent"
  period              = "300"
  statistic           = "Average"
  threshold           = var.memory_threshold
  alarm_description   = "This metric monitors memory utilization for cluster A"

  dimensions = {
    AutoScalingGroupName = "${var.cluster_a_name}-node"
  }

  alarm_actions = [aws_sns_topic.kops_alerts.arn]

  tags = {
    Name        = "${var.cluster_a_name}-memory-alarm"
    Environment = var.environment
    Project     = "kops-multicluster"
    Cluster     = "cluster-a"
  }
}

resource "aws_cloudwatch_metric_alarm" "cluster_a_disk_utilization" {
  alarm_name          = "${var.cluster_a_name}-high-disk"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "disk_used_percent"
  namespace           = "CWAgent"
  period              = "300"
  statistic           = "Average"
  threshold           = var.disk_threshold
  alarm_description   = "This metric monitors disk utilization for cluster A"

  dimensions = {
    AutoScalingGroupName = "${var.cluster_a_name}-node"
  }

  alarm_actions = [aws_sns_topic.kops_alerts.arn]

  tags = {
    Name        = "${var.cluster_a_name}-disk-alarm"
    Environment = var.environment
    Project     = "kops-multicluster"
    Cluster     = "cluster-a"
  }
}

# CloudWatch Alarms for Cluster B
resource "aws_cloudwatch_metric_alarm" "cluster_b_cpu_utilization" {
  alarm_name          = "${var.cluster_b_name}-high-cpu"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = "300"
  statistic           = "Average"
  threshold           = var.cpu_threshold
  alarm_description   = "This metric monitors EC2 CPU utilization for cluster B"

  dimensions = {
    AutoScalingGroupName = "${var.cluster_b_name}-node"
  }

  alarm_actions = [aws_sns_topic.kops_alerts.arn]

  tags = {
    Name        = "${var.cluster_b_name}-cpu-alarm"
    Environment = var.environment
    Project     = "kops-multicluster"
    Cluster     = "cluster-b"
  }
}

resource "aws_cloudwatch_metric_alarm" "cluster_b_memory_utilization" {
  alarm_name          = "${var.cluster_b_name}-high-memory"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "mem_used_percent"
  namespace           = "CWAgent"
  period              = "300"
  statistic           = "Average"
  threshold           = var.memory_threshold
  alarm_description   = "This metric monitors memory utilization for cluster B"

  dimensions = {
    AutoScalingGroupName = "${var.cluster_b_name}-node"
  }

  alarm_actions = [aws_sns_topic.kops_alerts.arn]

  tags = {
    Name        = "${var.cluster_b_name}-memory-alarm"
    Environment = var.environment
    Project     = "kops-multicluster"
    Cluster     = "cluster-b"
  }
}

resource "aws_cloudwatch_metric_alarm" "cluster_b_disk_utilization" {
  alarm_name          = "${var.cluster_b_name}-high-disk"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "disk_used_percent"
  namespace           = "CWAgent"
  period              = "300"
  statistic           = "Average"
  threshold           = var.disk_threshold
  alarm_description   = "This metric monitors disk utilization for cluster B"

  dimensions = {
    AutoScalingGroupName = "${var.cluster_b_name}-node"
  }

  alarm_actions = [aws_sns_topic.kops_alerts.arn]

  tags = {
    Name        = "${var.cluster_b_name}-disk-alarm"
    Environment = var.environment
    Project     = "kops-multicluster"
    Cluster     = "cluster-b"
  }
}

# SNS Topic for Alerts
resource "aws_sns_topic" "kops_alerts" {
  name = "kops-cluster-alerts-${var.environment}"

  tags = {
    Name        = "kops-alerts-topic"
    Environment = var.environment
    Project     = "kops-multicluster"
    ManagedBy   = "terraform"
  }
}

resource "aws_sns_topic_policy" "kops_alerts" {
  arn = aws_sns_topic.kops_alerts.arn

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "cloudwatch.amazonaws.com"
        }
        Action   = "SNS:Publish"
        Resource = aws_sns_topic.kops_alerts.arn
      }
    ]
  })
}

# CloudWatch Dashboard
resource "aws_cloudwatch_dashboard" "kops_clusters" {
  dashboard_name = "kops-clusters-${var.environment}"

  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/EC2", "CPUUtilization", "AutoScalingGroupName", "${var.cluster_a_name}-node", { "label": "Cluster A CPU" }],
            [".", ".", ".", "${var.cluster_b_name}-node", { "label": "Cluster B CPU" }]
          ]
          view    = "timeSeries"
          stacked = false
          region  = var.region
          title   = "Cluster CPU Utilization"
          period  = 300
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 0
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["CWAgent", "mem_used_percent", "AutoScalingGroupName", "${var.cluster_a_name}-node", { "label": "Cluster A Memory" }],
            [".", ".", ".", "${var.cluster_b_name}-node", { "label": "Cluster B Memory" }]
          ]
          view    = "timeSeries"
          stacked = false
          region  = var.region
          title   = "Cluster Memory Utilization"
          period  = 300
        }
      },
      {
        type   = "log"
        x      = 0
        y      = 6
        width  = 24
        height = 6

        properties = {
          query = "SOURCE '${aws_cloudwatch_log_group.kops_cluster_a.name}' | fields @timestamp, @message | sort @timestamp desc | limit 100"
          region = var.region
          title  = "Cluster A Logs"
        }
      }
    ]
  })
}