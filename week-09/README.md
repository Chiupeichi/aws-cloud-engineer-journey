# Week 09 — Docker, Amazon ECR, and Amazon ECS Fargate

## Objective

Containerize the Property API, store the image in Amazon ECR, and deploy it to
Amazon ECS using the Fargate launch type.

## Architecture

- A VPC across two Availability Zones
- Two public subnets
- An ECS Fargate cluster and service
- One task running the Property API on TCP port 8080
- An ECR repository named `property-api`
- CloudWatch Logs with seven-day retention
- A security group that allows inbound TCP 8080 for this training lab

The task receives a public IP. A NAT Gateway is not required for this lab.

## Application files

The Docker build context is `../propertylite` and contains:

- `app.py` — Flask API with `/health`, `/properties`, and
  `/properties/<listing_id>` endpoints
- `requirements.txt` — Python dependency list
- `rets_property_sample.csv` — synthetic sample data (no private training data)
- `Dockerfile` — Python 3.12 container image definition

## Deployment

```bash
cd ~/Desktop/AWS/week-09
terraform init
terraform apply -target=aws_ecr_repository.property_api

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
REGION=us-east-1
ECR_URI="$ACCOUNT_ID.dkr.ecr.$REGION.amazonaws.com/property-api"

aws ecr get-login-password --region "$REGION" \
  | docker login --username AWS --password-stdin "$ACCOUNT_ID.dkr.ecr.$REGION.amazonaws.com"

docker build --platform linux/amd64 -t property-api ../propertylite
docker tag property-api:latest "$ECR_URI:latest"
docker push "$ECR_URI:latest"

terraform apply
```

Type `yes` only after reviewing the Terraform plan.

## Verification

```bash
aws ecs describe-services \
  --cluster training-cluster \
  --services property-api-service \
  --region us-east-1 \
  --query 'services[0].{Running:runningCount,Desired:desiredCount,Status:status}'
```

After obtaining the task public IP, test:

```bash
curl http://PUBLIC_IP:8080/health
curl http://PUBLIC_IP:8080/properties
```

The health endpoint should return `{"status":"ok"}`.

## Cleanup

Fargate tasks and public IPv4 addresses incur charges while running. Destroy
the lab after collecting evidence:

```bash
terraform destroy
```
