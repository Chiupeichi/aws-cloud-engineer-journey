# PropertyLite Well-Architected Review

## Scope

This review covers the PropertyLite API running on Amazon ECS Fargate in the
`training-cluster` cluster and the `property-api-service` service in
`us-east-1`.

## Operational Excellence

- GitHub Actions defines a repeatable build and deployment workflow.
- The workflow uses AWS OIDC authentication instead of stored long-lived AWS
  access keys.
- CloudWatch provides CPU and memory visibility through the
  `PropertyLite-ECS` dashboard.
- Improvement: add automated application tests and deployment rollback checks
  before promoting an image.

## Security

- The GitHub OIDC trust policy is restricted to the repository's `main`
  branch.
- ECS tasks run in AWS-managed infrastructure and the deployment role is
  separate from the application task role.
- Improvement: replace broad managed deployment policies with a custom
  least-privilege IAM policy and regularly review security groups and IAM
  permissions.

## Reliability

- The ECS service maintains the desired task count and replaces failed tasks.
- The deployment workflow waits for the ECS service to become stable.
- A CloudWatch CPU alarm sends notifications through the confirmed
  `property-api-alerts` SNS topic.
- Improvement: run tasks across multiple Availability Zones and place the
  service behind an Application Load Balancer with health checks.

## Performance Efficiency

- CPU and memory utilization are visible on the CloudWatch dashboard.
- ECS Fargate allows task CPU and memory settings to be adjusted without
  managing servers.
- Improvement: review utilization trends and right-size the task definition;
  add ECS Service Auto Scaling when traffic becomes variable.

## Cost Optimization

- Cost Explorer showed approximately USD 1.92 for Amazon ECS and USD 0.78 for
  Amazon VPC for December 1-10, 2026. ECR and S3 costs were minimal.
- Improvement: stop training resources when they are not needed, remove stale
  ECR images, and review whether public IPv4 and networking resources are still
  required.

## Sustainability

- Fargate avoids permanently provisioned application servers and can align
  capacity with demand.
- Improvement: right-size tasks, use autoscaling, remove unused images and
  resources, and minimize unnecessary deployments.

## Trusted Advisor

The Trusted Advisor API returned `SubscriptionRequiredException` because the
account does not have a Premium Support subscription. This limitation was
recorded instead of upgrading the support plan solely for this lab.

## Priority Actions

1. Replace broad deployment permissions with least-privilege IAM permissions.
2. Add an Application Load Balancer, multi-AZ tasks, and health-based rollback.
3. Add automated tests and image vulnerability scanning to CI/CD.
4. Review ECS and VPC costs and clean up training resources after the lab.
5. Configure autoscaling after enough utilization data has been collected.
