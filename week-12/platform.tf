locals {
  properties = csvdecode(file("${path.module}/../propertylite/rets_property_sample.csv"))
  properties_by_id = {
    for property in local.properties : property.L_ListingID => property
  }
}

resource "aws_dynamodb_table" "properties" {
  name         = "propertylite-properties-week12"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "L_ListingID"

  attribute {
    name = "L_ListingID"
    type = "S"
  }

  point_in_time_recovery {
    enabled = true
  }
}

resource "aws_dynamodb_table_item" "property" {
  for_each   = local.properties_by_id
  table_name = aws_dynamodb_table.properties.name
  hash_key   = aws_dynamodb_table.properties.hash_key

  item = jsonencode({
    for key, value in each.value : key => { S = value }
  })
}

resource "aws_security_group" "alb" {
  name        = "propertylite-alb-week12"
  description = "Allow public HTTP traffic"
  vpc_id      = module.vpc.vpc_id

  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_lb" "property_api" {
  name               = "propertylite-week12"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = module.vpc.public_subnets
}

resource "aws_lb_target_group" "property_api" {
  name        = "property-api-week12"
  port        = 8080
  protocol    = "HTTP"
  target_type = "ip"
  vpc_id      = module.vpc.vpc_id

  health_check {
    enabled             = true
    path                = "/health"
    matcher             = "200"
    healthy_threshold   = 2
    unhealthy_threshold = 3
    interval            = 30
  }
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.property_api.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.property_api.arn
  }
}

resource "terraform_data" "property_api_image" {
  triggers_replace = [
    filesha256("${path.module}/../propertylite/app.py"),
    filesha256("${path.module}/../propertylite/Dockerfile"),
    filesha256("${path.module}/../propertylite/requirements.txt")
  ]

  provisioner "local-exec" {
    working_dir = "${path.module}/../propertylite"
    command     = <<-EOT
      aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin ${data.aws_caller_identity.current.account_id}.dkr.ecr.us-east-1.amazonaws.com
      docker build --platform linux/amd64 -t ${aws_ecr_repository.property_api.repository_url}:latest .
      docker push ${aws_ecr_repository.property_api.repository_url}:latest
    EOT
  }

  depends_on = [aws_ecr_repository.property_api]
}
