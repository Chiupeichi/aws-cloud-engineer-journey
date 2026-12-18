variable "alert_email" {
  description = "Optional email address for CloudWatch alarm notifications"
  type        = string
  default     = ""
}

resource "aws_sns_topic" "alerts" {
  name = "property-api-alerts-week12"
}

resource "aws_sns_topic_subscription" "email" {
  count     = var.alert_email == "" ? 0 : 1
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

resource "aws_cloudwatch_metric_alarm" "high_cpu" {
  alarm_name          = "property-api-week12-high-cpu"
  alarm_description   = "Alert when the PropertyLite ECS service CPU exceeds 80 percent"
  namespace           = "AWS/ECS"
  metric_name         = "CPUUtilization"
  statistic           = "Average"
  period              = 300
  evaluation_periods  = 1
  threshold           = 80
  comparison_operator = "GreaterThanThreshold"
  treat_missing_data  = "notBreaching"

  dimensions = {
    ClusterName = aws_ecs_cluster.training.name
    ServiceName = aws_ecs_service.property_api.name
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]
}

resource "aws_cloudwatch_dashboard" "propertylite" {
  dashboard_name = "PropertyLite-Week12"

  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6
        properties = {
          title  = "ECS CPU Utilization"
          region = "us-east-1"
          stat   = "Average"
          period = 300
          metrics = [[
            "AWS/ECS",
            "CPUUtilization",
            "ClusterName",
            aws_ecs_cluster.training.name,
            "ServiceName",
            aws_ecs_service.property_api.name
          ]]
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 0
        width  = 12
        height = 6
        properties = {
          title  = "ECS Memory Utilization"
          region = "us-east-1"
          stat   = "Average"
          period = 300
          metrics = [[
            "AWS/ECS",
            "MemoryUtilization",
            "ClusterName",
            aws_ecs_cluster.training.name,
            "ServiceName",
            aws_ecs_service.property_api.name
          ]]
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 6
        width  = 12
        height = 6
        properties = {
          title  = "ALB Request Count"
          region = "us-east-1"
          stat   = "Sum"
          period = 300
          metrics = [[
            "AWS/ApplicationELB",
            "RequestCount",
            "LoadBalancer",
            aws_lb.property_api.arn_suffix
          ]]
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 6
        width  = 12
        height = 6
        properties = {
          title  = "ALB Target Response Time"
          region = "us-east-1"
          stat   = "Average"
          period = 300
          metrics = [[
            "AWS/ApplicationELB",
            "TargetResponseTime",
            "LoadBalancer",
            aws_lb.property_api.arn_suffix
          ]]
        }
      }
    ]
  })
}

output "sns_topic_arn" {
  value = aws_sns_topic.alerts.arn
}

output "cloudwatch_dashboard_name" {
  value = aws_cloudwatch_dashboard.propertylite.dashboard_name
}
