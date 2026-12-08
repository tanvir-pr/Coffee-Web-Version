# Deploy Crema to AWS (beginner guide)

This guide deploys the coffee shop app to **your own AWS account** in **eu-central-1** for a one-week university lab demo, then tears everything down.

Architecture details and how each professor requirement is met: [aws-architecture.md](./aws-architecture.md).

## What you will get

- Public URL: `http://<load-balancer-dns>/` (Next.js UI)
- API health: `http://<load-balancer-dns>/health`
- PostgreSQL on **RDS**, Redis in a **Docker** sidecar (no ElastiCache bill)
- **S3** bucket for menu images; **Lambda** builds thumbnails when you upload to `uploads/`
- **ECS on EC2** (orchestrator) with **Auto Scaling** capacity and an **Application Load Balancer**

Estimated cost for ~1 week at low traffic: roughly **$15–22 USD** (ALB, 2× small EC2, RDS, VPC interface endpoints). See [aws-architecture.md](./aws-architecture.md) for a line-item table. A **$10/month budget alert** email is created if you set `budget_email` (warning only — tear down when done).

---

## Prerequisites (Windows)

1. **AWS account** with permissions to create VPC, EC2, ECS, RDS, S3, Lambda, IAM, and Budgets.
2. **AWS CLI v2** — [Install](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html).  
   Verify: `aws --version`
3. **Terraform 1.5+** — [Install](https://developer.hashicorp.com/terraform/install).  
   Verify: `terraform version`
4. **Docker Desktop** — for building images.  
   Verify: `docker version`
5. **Git** and this repository cloned locally.

### Configure AWS credentials

```powershell
aws configure
# AWS Access Key ID, Secret, default region: eu-central-1, output: json
```

Or use AWS SSO / university lab role — any method the CLI accepts is fine. Test:

```powershell
aws sts get-caller-identity
```

---

## Step 1 — Terraform variables

```powershell
cd infra\aws\terraform
copy terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` and set at minimum:

```hcl
budget_email = "your.email@university.edu"
```

Optional: change `project_name` if you deploy multiple times in one account (names must be unique).

---

## Step 2 — Build the Lambda package (image thumbnails)

From **Git Bash** or WSL (or Linux/macOS):

```bash
cd infra/aws
chmod +x scripts/*.sh
./scripts/build-lambda.sh
```

On Windows without Bash, run in WSL or:

```powershell
python -m pip install Pillow -t infra\aws\.build\image-processor
copy infra\aws\lambda\image_processor\handler.py infra\aws\.build\image-processor\
# Then zip the folder contents to infra\aws\.build\image-processor.zip
```

Terraform needs `infra/aws/.build/image-processor.zip` to exist before `terraform apply`.

---

## Step 3 — First Terraform apply (infrastructure + empty ECR)

```powershell
cd infra\aws\terraform
terraform init
terraform fmt -recursive
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
```

This creates VPC, ALB, ASG, ECS cluster, RDS, S3, Lambda, ECR repos, SSM secrets, and budget alert.  
**ECS services may stay unhealthy until images are pushed** — that is expected on the first run.

Save outputs:

```powershell
terraform output app_url
terraform output -json
```

---

## Step 4 — Build and push Docker images to ECR

From Git Bash / WSL, at **repo root**:

```bash
export AWS_REGION=eu-central-1
./infra/aws/scripts/build-push-images.sh latest
```

This builds `services/api` and `apps/web` (monorepo Dockerfile) and pushes to the ECR URLs from Terraform.

To use a version tag, pass it as the first argument and set `api_image_tag` / `web_image_tag` in `terraform.tfvars`, then `terraform apply` again.

---

## Step 5 — Redeploy ECS services

```bash
./infra/aws/scripts/ecs-force-deploy.sh
```

Wait until services are stable (5–15 minutes):

```bash
aws ecs wait services-stable --cluster $(terraform -chdir=infra/aws/terraform output -raw ecs_cluster_name) --services api web --region eu-central-1
```

Open the app:

```powershell
terraform output app_url
```

You should see the menu. Demo logins are seeded when `SEED_DEMO_DATA=true` (set in the Terraform task definition).

---

## Demo script for your professor

Use the AWS Console (eu-central-1) and the live URL from `terraform output app_url`.

| Requirement | What to show |
|---------------|----------------|
| VPC | VPC → your `crema-lab` VPC, public + private subnets, no NAT Gateway |
| ALB + ASG | EC2 → Auto Scaling Groups → `crema-lab-ecs-asg`; EC2 → Load Balancers → listener rules `/` → web, `/v1/*` and `/health` → API |
| 2 EC2 services | ECS → Cluster → Services **web** and **api** (separate task definitions on EC2 capacity) |
| RDS | RDS → `crema-lab-postgres` in private subnets |
| Docker | ECS → Task definitions → container images from ECR |
| ECS orchestrator | ECS cluster, services, capacity provider linked to ASG |
| S3 | S3 → bucket `crema-lab-menu-assets-<account-id>` |
| Lambda | Upload a JPEG: `aws s3 cp photo.jpg s3://<bucket>/uploads/demo.jpg` → Lambda runs → object under `thumbnails/` |
| Serverless | Same Lambda + S3 event (no servers managing the resize job) |

### ASG self-healing demo

1. EC2 → Instances → pick an instance tagged `crema-lab-ecs`.
2. Instance state → **Terminate**.
3. Watch ASG replace the instance and ECS reschedule tasks; site recovers after a few minutes.

### Lambda demo

```powershell
aws s3 cp .\sample.jpg s3://<assets-bucket>/uploads/prof-demo.jpg --region eu-central-1
aws s3 ls s3://<assets-bucket>/thumbnails/ --region eu-central-1
```

CloudWatch → Log groups → `/aws/lambda/crema-lab-image-processor` for logs.

---

## Things you must provide yourself

| Item | Where |
|------|--------|
| AWS credentials | `aws configure` or SSO |
| `budget_email` | `terraform.tfvars` |
| Optional custom domain | ACM + HTTPS listener (not included; HTTP only for cost) |
| Stripe / Google OAuth | Only if you extend `.env` / SSM for production payments (lab uses dev checkout) |
| `jwt_secret`, DB password | Generated by Terraform → SSM (do not commit) |

---

## Update app code later

1. Change code locally; test with `pnpm dev` / `docker compose`.
2. `./infra/aws/scripts/build-push-images.sh v2`
3. Set image tags in `terraform.tfvars` if not using `latest`, then `terraform apply`
4. `./infra/aws/scripts/ecs-force-deploy.sh`

Database migrations run automatically when the API container starts (`alembic upgrade head` in the API Dockerfile).

---

## Teardown checklist (~after 1 week)

Do this in order so nothing keeps billing.

1. **Empty S3 bucket** (required before Terraform can delete it if objects exist):

   ```powershell
   aws s3 rm s3://<assets-bucket> --recursive --region eu-central-1
   ```

2. **Terraform destroy** (from `infra\aws\terraform`):

   ```powershell
   terraform destroy
   ```

3. **Manual checks** (console or CLI):

   - **ECR**: Elastic Container Registry → delete `crema-lab-api` / `crema-lab-web` repositories if images remain.
   - **Snapshots**: RDS snapshots (destroy skips final snapshot by design; confirm none left).
   - **Elastic IPs**: none should remain (not used in this stack).
   - **CloudWatch**: log groups may linger until retention expires; optional delete `/ecs/crema-lab-*` and Lambda logs.
   - **Budget**: Budgets are in **us-east-1** console → delete `crema-lab-weekly-budget` if desired.
   - **SSM**: parameters under `/crema/lab/` removed by destroy; verify Parameter Store is empty.

4. Confirm in **Billing** → no running EC2, RDS, or ALB in eu-central-1.

---

## Troubleshooting

| Symptom | Fix |
|---------|-----|
| `terraform apply` fails on Lambda zip | Run `build-lambda.sh` first |
| ECS tasks `CannotPullContainerError` | Push images to ECR; check VPC endpoints / instance has public IP |
| 502 from ALB | Wait for health checks; check `/ecs/crema-lab-api` logs |
| API cannot reach RDS | Security groups: RDS allows 5432 from ECS instances |
| Budget create fails | Confirm `budget_email` is valid; Budgets API uses us-east-1 (handled in Terraform) |

For local development, nothing changes: still use `infra/docker-compose.yml` and root `package.json` scripts.