# Week 12 — PropertyLite Production Capstone

This capstone deploys PropertyLite as a production-style AWS workload using Terraform.

## Architecture

```mermaid
flowchart LR
    User[Client] --> ALB[Application Load Balancer\nPublic subnets in 2 AZs]
    ALB --> ECS[ECS Fargate service\nPrivate subnets in 2 AZs]
    ECS --> DDB[(DynamoDB\nPITR enabled)]
    ECS --> CW[CloudWatch Logs and Metrics]
    CW --> Alarm[High CPU Alarm]
    Alarm --> SNS[SNS Topic]
    GHA[GitHub Actions OIDC] --> ECR[ECR Repository]
    ECR --> ECS
    NAT[NAT Gateway] --> Internet[Internet]
    ECS --> NAT
```

The internet-facing ALB is the only public application entry point. Fargate tasks run without public IP addresses in private subnets. The task role grants only DynamoDB `GetItem` and `Scan` access to the application table.

## Components

- VPC `10.12.0.0/16` across `us-east-1a` and `us-east-1b`
- Two public and two private subnets with one NAT Gateway
- Public ALB with `/health` target checks
- ECS Fargate service in private subnets
- ECR repository with image scanning enabled
- DynamoDB table with on-demand billing and point-in-time recovery
- CloudWatch log group, dashboard, CPU alarm, and SNS topic
- GitHub Actions deployment using AWS OIDC

## Deploy

Prerequisites: Terraform, AWS CLI credentials, Docker, and a running Docker daemon.

```bash
terraform -chdir=week-12 init
terraform -chdir=week-12 validate
terraform -chdir=week-12 plan -out=tfplan
terraform -chdir=week-12 apply tfplan
```

To add an email alarm subscription without committing an address:

```bash
terraform -chdir=week-12 apply -var='alert_email=YOUR_EMAIL'
```

Confirm the subscription from the email sent by AWS.

## Verification

```bash
APP_URL=$(terraform -chdir=week-12 output -raw application_url)
curl -i "$APP_URL/health"
curl -s "$APP_URL/properties" | python3 -m json.tool
curl -s "$APP_URL/properties/R100234" | python3 -m json.tool
aws ecs wait services-stable --cluster propertylite-week12-cluster --services property-api-week12-service --region us-east-1
```

Verified on December 17, 2026: the health endpoint returned HTTP 200, the list and single-property endpoints returned DynamoDB data, and the ECS service reached a stable state.

## Depth Items

1. DynamoDB point-in-time recovery and a documented backup/restore drill: [backup-restore-drill.md](backup-restore-drill.md)
2. Multi-AZ failure and recovery procedure: [disaster-recovery-runbook.md](disaster-recovery-runbook.md)

## Cleanup

The ALB, NAT Gateway, Fargate service, and other resources incur charges while running.

```bash
terraform -chdir=week-12 destroy
```
