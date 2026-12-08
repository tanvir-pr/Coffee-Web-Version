# AWS architecture (Crema lab)

Region: **eu-central-1** (Frankfurt). Cost-conscious: **no NAT Gateway**; ECS EC2 instances run in **public subnets** with security groups; **RDS** sits in **private subnets**; free **S3 gateway endpoint**; ECS hosts have public IPs and reach ECR/SSM/Logs through the Internet Gateway. Interface endpoints for ECR/SSM/Logs are optional (`enable_interface_endpoints = true`, ~$3.5/day extra).

## Diagram

```mermaid
flowchart TB
  subgraph internet [Internet]
    User[Browser]
  end

  subgraph vpc [VPC 10.0.0.0/16]
    subgraph public [Public subnets AZ-a / AZ-b]
      ALB[Application Load Balancer]
      ASG[Auto Scaling Group ECS EC2 instances]
      VPCE[VPC Interface Endpoints ECR SSM Logs]
    end

    subgraph private [Private subnets AZ-a / AZ-b]
      RDS[(RDS PostgreSQL)]
    end

    subgraph ecs [ECS cluster on EC2]
      WEB[Service web Next.js :3000]
      API[Service api FastAPI :8000]
      REDIS[Container redis sidecar]
    end

    S3[(S3 menu assets)]
  end

  Lambda[Lambda image_processor]

  User --> ALB
  ALB -->|"/" default| WEB
  ALB -->|"/health /v1/*"| API
  WEB -->|API_URL ALB /v1| API
  API --> REDIS
  API --> RDS
  API --> S3
  ASG --- ecs
  S3 -->|ObjectCreated uploads/| Lambda
  Lambda --> S3
  ecs --> VPCE
  ecs --> S3
```

## Professor requirements mapping

| # | Requirement | AWS resource / implementation | Terraform / code |
|---|-------------|------------------------------|------------------|
| 1 | Auto Scaling Group + Load Balancer | `aws_autoscaling_group.ecs` + `aws_lb.main` with path rules | `asg.tf`, `alb.tf` |
| 2 | Storage on S3 | Menu/assets bucket `aws_s3_bucket.assets` | `s3.tf`; API env `S3_BUCKET` in `ecs.tf` |
| 3 | ≥2 EC2 services | ECS services **web** and **api** on EC2 capacity (separate task definitions) | `ecs.tf` |
| 4 | RDS | `aws_db_instance.postgres` (Postgres 16, private subnets) | `rds.tf`; credentials in SSM |
| 5 | VPC | `aws_vpc.main`, public/private subnets, IGW, route tables | `vpc.tf` |
| 6 | Docker | Images in **ECR**; tasks from Dockerfiles | `ecr.tf`, `services/api/Dockerfile`, `apps/web/Dockerfile` |
| 7 | Serverless | S3 event → Lambda (thumbnail pipeline) | `lambda.tf`, `s3.tf`, `lambda/image_processor/` |
| 8 | Orchestrator | **Amazon ECS** on EC2 with capacity provider | `ecs.tf`, `asg.tf` |
| 9 | AWS Lambda | `aws_lambda_function.image_processor` | `lambda.tf` |

## Network and routing

- **ALB (HTTP :80)**  
  - Default: Next.js **web** target group (port 3000).  
  - `/health`, `/v1/*`: **api** target group (port 8000) for demos and direct API access.  
- **Next.js** still proxies browser calls via `/backend/*` to `API_URL`. In AWS, `API_URL` is the ALB DNS name so server-side fetches hit `/v1/...` through the same ALB rules.  
- **Redis**: runs as a **sidecar** in the API task (`redis://redis:6379/0`), not ElastiCache.

## Secrets and configuration

| Secret / config | Source |
|-----------------|--------|
| `DATABASE_URL` | Terraform → SSM SecureString; injected into API task |
| `JWT_SECRET`, `KDS_TOKEN` | Random in Terraform → SSM |
| `CORS_ORIGINS` | ALB HTTP/HTTPS-style origins built from ALB DNS |
| Demo catalog seed | `SEED_DEMO_DATA=true` on API (see `services/api/app/main.py`) |

Nothing sensitive is committed; use `terraform.tfvars` (gitignored) for `budget_email` only.

## Estimated cost (1 week, low traffic)

Rough USD **per week** (168 hours, eu-central-1 on-demand); prices vary by account/discounts:

| Component | Assumption | ~Weekly |
|-----------|------------|---------|
| 2 × `t3.small` EC2 + 30 GB gp3 root each | On 24/7 | ~$9 |
| Application Load Balancer | 1 ALB + low LCU | ~$5–6 |
| RDS `db.t4g.micro` | 20 GB gp3 | ~$3.5 |
| Public IPv4 addresses | 2 EC2 + 2 ALB | ~$3.4 |
| S3 + Lambda + logs + ECR | Demo uploads only | &lt;$1 |
| VPC interface endpoints | Off by default | $0 (≈$24/week if enabled) |
| **Total** | | **~$21–23/week (~$3/day)** |

To reduce cost further (trade-offs for the lab):

- Run **1** EC2 instance (`ecs_capacity_desired = 1`, `min = 1`) — still valid for demo but less HA.
- Teardown promptly with `terraform destroy`.

The **$10 monthly budget** alert warns early; it does not cap spend — you must destroy resources when finished.

## File layout

```
infra/aws/
  terraform/          # All Terraform (*.tf)
  lambda/             # Lambda source
  scripts/            # build-lambda, build-push-images, ecs-force-deploy
docs/
  aws-deploy.md       # Step-by-step deploy/teardown
  aws-architecture.md # This file
```