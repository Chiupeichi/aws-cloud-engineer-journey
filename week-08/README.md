# Week 8 - Infrastructure as Code

## Overview

In this lab, I used Terraform to reproduce the Week 5 VPC architecture as Infrastructure as Code. The infrastructure was deployed in the `us-east-1` region.

## Resources Created

- One VPC named `training-vpc-tf` with CIDR `10.1.0.0/16`
- Two public subnets in `us-east-1a` and `us-east-1b`
- Two private subnets in `us-east-1a` and `us-east-1b`
- One Internet Gateway
- One NAT Gateway with an Elastic IP
- Public and private route tables and route associations

Terraform successfully created 19 resources:

```text
Apply complete! Resources: 19 added, 0 changed, 0 destroyed.
```

## Terraform Commands

### `terraform init`

Initializes the working directory and downloads the required AWS provider and VPC module.

### `terraform plan`

Creates a preview of the infrastructure changes before anything is created or modified. I reviewed the plan and confirmed that it showed 19 resources to add, 0 to change, and 0 to destroy.

### `terraform apply`

Creates or updates the AWS resources defined in `main.tf`. Terraform asks for confirmation before applying the changes.

### `terraform destroy`

Deletes all resources managed by this Terraform configuration. This is important for preventing unnecessary AWS charges, especially from the NAT Gateway.

## Why Terraform State Matters

Terraform state records the relationship between the resources in `main.tf` and the real resources in AWS. Terraform uses this state to determine what must be created, changed, or deleted. Resources managed by Terraform should not be manually edited or deleted in the AWS Console because that can cause state drift.

The `.terraform/` directory and Terraform state files are excluded through `.gitignore` because they are generated locally and state files may contain sensitive information.

## Verification

The VPC can be verified with:

```bash
aws ec2 describe-vpcs \
  --region us-east-1 \
  --filters "Name=tag:Name,Values=training-vpc-tf" \
  --query "Vpcs[*].[VpcId,CidrBlock,State]" \
  --output table
```

Expected values:

- CIDR: `10.1.0.0/16`
- State: `available`

## Cleanup

After verification, remove the lab infrastructure with:

```bash
terraform destroy
```

Enter `yes` when prompted and confirm that Terraform reports `Destroy complete!`.
