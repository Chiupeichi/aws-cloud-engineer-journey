# PropertyLite Disaster Recovery Runbook

## Scope

This runbook covers task failure, Availability Zone impairment, data recovery, and full infrastructure recreation for the Week 12 environment.

## Detection

- ALB target health and HTTP 5xx metrics
- ECS desired versus running task count
- CloudWatch dashboard `PropertyLite-Week12`
- Alarm `property-api-week12-high-cpu`
- Application logs in `/ecs/property-api-week12`

## Task or container failure

1. Check ECS service events and stopped-task reasons.
2. Inspect CloudWatch application logs.
3. Confirm the ALB still has at least one healthy target.
4. If the image is faulty, redeploy the last known-good ECR image through GitHub Actions.
5. Wait for the service to stabilize and test `/health` and `/properties`.

## Availability Zone impairment

The ALB spans two public subnets and ECS tasks can run in two private subnets. During an AZ impairment:

1. Verify which targets and tasks are unhealthy.
2. Allow ECS to replace tasks in the healthy AZ.
3. Confirm ALB healthy-host count is at least one.
4. Test application endpoints externally.
5. After AWS reports recovery, confirm tasks can again be placed across both AZs.

This lab uses one NAT Gateway for cost control, so the NAT Gateway is a documented single point of failure for outbound task traffic. A production enhancement would deploy one NAT Gateway per AZ and route each private subnet to its local gateway.

## DynamoDB data incident

1. Stop any process that is corrupting data.
2. Determine the last known-good UTC timestamp.
3. Follow [backup-restore-drill.md](backup-restore-drill.md) to restore to a new table.
4. Validate record counts and known listings.
5. Update the ECS task configuration to use the restored table only after approval.
6. Keep the original table for investigation until recovery is accepted.

## Complete regional rebuild

1. Select a recovery region and confirm service quotas and provider availability.
2. Copy or rebuild the container image in an ECR repository in that region.
3. Restore DynamoDB from an available cross-region backup or export. Current lab PITR is regional, so cross-region backup replication is a production enhancement.
4. Parameterize Terraform region and AZ values for the recovery region.
5. Run `terraform init`, `validate`, `plan`, and `apply`.
6. Verify ALB health, ECS stability, data endpoints, logging, alarms, and SNS delivery.
7. Direct DNS or clients to the recovered application URL.

## Full recreation test

The capstone acceptance test is:

```bash
terraform -chdir=week-12 destroy
terraform -chdir=week-12 apply
```

After recreation, repeat all commands in the README verification section. Destruction must only be performed after confirming the exact workspace and preserving required evidence.
