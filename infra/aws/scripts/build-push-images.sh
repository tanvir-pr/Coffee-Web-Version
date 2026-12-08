#!/usr/bin/env bash
# Build and push Crema Docker images to ECR. Run from repo root after terraform apply (needs ECR URLs).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
TF_DIR="$(cd "$(dirname "$0")/../terraform" && pwd)"
TAG="${1:-latest}"
REGION="${AWS_REGION:-eu-central-1}"

cd "$TF_DIR"
API_REPO="$(terraform output -raw ecr_api_repository_url)"
WEB_REPO="$(terraform output -raw ecr_web_repository_url)"
ACCOUNT="$(aws sts get-caller-identity --query Account --output text)"

aws ecr get-login-password --region "$REGION" | docker login --username AWS --password-stdin "${ACCOUNT}.dkr.ecr.${REGION}.amazonaws.com"

echo "Building API..."
docker build -t "${API_REPO}:${TAG}" "$ROOT/services/api"
docker push "${API_REPO}:${TAG}"

echo "Building Web..."
docker build -t "${WEB_REPO}:${TAG}" -f "$ROOT/apps/web/Dockerfile" "$ROOT"
docker push "${WEB_REPO}:${TAG}"

echo "Done. Images:"
echo "  ${API_REPO}:${TAG}"
echo "  ${WEB_REPO}:${TAG}"