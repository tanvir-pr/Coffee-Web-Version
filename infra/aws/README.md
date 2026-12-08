# AWS lab infrastructure

Terraform, Lambda, and helper scripts for deploying Crema to **eu-central-1**.

- **Deploy guide (start here):** [../../docs/aws-deploy.md](../../docs/aws-deploy.md)
- **Architecture & requirement mapping:** [../../docs/aws-architecture.md](../../docs/aws-architecture.md)

Quick path:

```bash
./scripts/build-lambda.sh
cd terraform && terraform init && terraform apply
../scripts/build-push-images.sh
../scripts/ecs-force-deploy.sh
```