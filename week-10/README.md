# Week 10 - CI/CD with GitHub Actions and AWS OIDC

## Objective

Automate the deployment of PropertyLite to Amazon ECS Fargate whenever application or workflow changes are pushed to the `main` branch.

## Deployment flow

1. GitHub Actions checks out the repository.
2. GitHub requests an OIDC identity token for the workflow run.
3. AWS STS validates that token and issues temporary credentials for `github-actions-deploy-role`.
4. The workflow builds the PropertyLite Docker image.
5. It pushes both `latest` and the Git commit SHA tag to Amazon ECR.
6. It forces `property-api-service` on `training-cluster` to start a new ECS deployment.
7. The workflow waits until the ECS service is stable.

The active workflow is stored at `/.github/workflows/deploy.yml`, because GitHub only discovers workflow files in the repository's root `.github/workflows` directory.

## Why OIDC is safer than AWS access keys in GitHub Secrets

OIDC avoids storing a long-lived AWS access key and secret key in GitHub. Each workflow run requests short-lived AWS credentials that expire automatically. The IAM trust policy also limits access to the `main` branch of `Chiupeichi/aws-cloud-engineer-journey`, so workflows from other repositories or branches cannot assume the role. If a workflow run is compromised, the temporary credentials have a much smaller useful lifetime than permanent IAM user credentials. This also removes the need to manually rotate AWS keys stored as repository secrets.

## AWS resources used

- OIDC provider: `token.actions.githubusercontent.com`
- IAM role: `github-actions-deploy-role`
- ECR repository: `property-api`
- ECS cluster: `training-cluster`
- ECS service: `property-api-service`
- AWS Region: `us-east-1`

## Verification

The `/health` route was updated to include a deployment version marker:

```json
{"status":"ok","version":"1.1"}
```

A successful lab requires:

- A green GitHub Actions workflow run.
- A new ECS deployment event at approximately the same time.
- One desired and one running ECS task.
- The public `/health` endpoint returning version `1.1`.

## Security note

The AWS-managed ECR PowerUser and ECS FullAccess policies are used for this training lab. A production deployment should replace them with a custom least-privilege policy scoped to the specific ECR repository, ECS cluster, and ECS service.
