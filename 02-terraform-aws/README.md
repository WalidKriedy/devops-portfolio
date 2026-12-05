# Terraform — AWS Infrastructure

Modular, multi-environment AWS infrastructure: VPC, EKS and RDS PostgreSQL, with remote state in S3 and state locking in DynamoDB.

## Architecture

```mermaid
flowchart LR
    subgraph VPC["VPC 10.20.0.0/16 (3 AZs)"]
      subgraph Public
        alb[ALB] --- nat[NAT Gateway x3]
      end
      subgraph Private
        eks[EKS managed node groups]
      end
      subgraph Database
        rds[(RDS PostgreSQL<br/>Multi-AZ)]
      end
    end
    alb --> eks --> rds
    eks --> nat --> igw((Internet))
```

## Layout

```
bootstrap/                 One-time: S3 state bucket + DynamoDB lock table
modules/vpc/               VPC, public/private/database subnets, NAT, flow logs
modules/eks/               EKS cluster, managed node groups, IRSA OIDC provider
modules/rds/               PostgreSQL Multi-AZ, encrypted, automated backups
environments/staging/      Small, single-NAT, cost-optimized
environments/production/   NAT per AZ, Multi-AZ RDS, deletion protection
```

## Usage

```bash
# 1. One-time state backend
cd bootstrap && terraform init && terraform apply

# 2. Environment
cd ../environments/production
terraform init
terraform plan -out=tfplan
terraform apply tfplan
```

## Practices applied

- **Remote state** with versioning, SSE encryption and DynamoDB locking.
- **Module boundaries** per concern; environments only compose modules and set inputs.
- **Pinned provider and module versions** for reproducible plans.
- **Default tags** applied at provider level (`Environment`, `Owner`, `ManagedBy`).
- **No secrets in code** — RDS master password managed by AWS Secrets Manager (`manage_master_user_password`).
- **Least-privilege IAM** via IRSA for workloads instead of node instance roles.
- **CI integration** — `fmt`, `validate`, `tflint`, `checkov` and `plan` run in GitLab CI (see [03-gitlab-cicd](../03-gitlab-cicd)).
