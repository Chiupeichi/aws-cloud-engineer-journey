terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

data "aws_caller_identity" "current" {}

resource "aws_ecr_repository" "property_api" {
  name         = "property-api-week12"
  force_delete = true

  image_scanning_configuration {
    scan_on_push = true
  }
}

module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "5.8.1"

  name = "propertylite-production"
  cidr = "10.12.0.0/16"

  azs             = ["us-east-1a", "us-east-1b"]
  public_subnets  = ["10.12.1.0/24", "10.12.2.0/24"]
  private_subnets = ["10.12.101.0/24", "10.12.102.0/24"]

  enable_nat_gateway = true
  single_nat_gateway = true
}

resource "aws_security_group" "property_api" {
  name        = "property-api-week12"
  description = "Allow PropertyLite traffic from the ALB"
  vpc_id      = module.vpc.vpc_id

  ingress {
    description     = "Property API from ALB"
    from_port       = 8080
    to_port         = 8080
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_ecs_cluster" "training" {
  name = "propertylite-week12-cluster"
}

resource "aws_cloudwatch_log_group" "property_api" {
  name              = "/ecs/property-api-week12"
  retention_in_days = 7
}

resource "aws_iam_role" "ecs_task_execution" {
  name = "ecs-task-execution-role-week12"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ecs-tasks.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ecs_task_execution" {
  role       = aws_iam_role.ecs_task_execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

resource "aws_iam_role" "ecs_task" {
  name = "property-api-task-role-week12"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ecs-tasks.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy" "dynamodb_read" {
  name = "property-api-dynamodb-read"
  role = aws_iam_role.ecs_task.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["dynamodb:GetItem", "dynamodb:Scan"]
      Resource = aws_dynamodb_table.properties.arn
    }]
  })
}

resource "aws_ecs_task_definition" "property_api" {
  family                   = "property-api-week12"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = "256"
  memory                   = "512"
  execution_role_arn       = aws_iam_role.ecs_task_execution.arn
  task_role_arn            = aws_iam_role.ecs_task.arn

  runtime_platform {
    operating_system_family = "LINUX"
    cpu_architecture        = "X86_64"
  }

  container_definitions = jsonencode([{
    name      = "property-api"
    image     = "${aws_ecr_repository.property_api.repository_url}:latest"
    essential = true

    environment = [{
      name  = "PROPERTY_TABLE_NAME"
      value = aws_dynamodb_table.properties.name
    }]

    portMappings = [{
      containerPort = 8080
      hostPort      = 8080
      protocol      = "tcp"
    }]

    logConfiguration = {
      logDriver = "awslogs"
      options = {
        awslogs-group         = aws_cloudwatch_log_group.property_api.name
        awslogs-region        = "us-east-1"
        awslogs-stream-prefix = "ecs"
      }
    }
  }])
}

resource "aws_ecs_service" "property_api" {
  name            = "property-api-week12-service"
  cluster         = aws_ecs_cluster.training.id
  task_definition = aws_ecs_task_definition.property_api.arn
  desired_count   = 1
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = module.vpc.private_subnets
    security_groups  = [aws_security_group.property_api.id]
    assign_public_ip = false
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.property_api.arn
    container_name   = "property-api"
    container_port   = 8080
  }

  health_check_grace_period_seconds = 60

  depends_on = [
    aws_iam_role_policy_attachment.ecs_task_execution,
    aws_lb_listener.http,
    terraform_data.property_api_image
  ]
}

output "ecr_repository_url" {
  value = aws_ecr_repository.property_api.repository_url
}

output "ecs_cluster_name" {
  value = aws_ecs_cluster.training.name
}

output "ecs_service_name" {
  value = aws_ecs_service.property_api.name
}

output "application_url" {
  value = "http://${aws_lb.property_api.dns_name}"
}
