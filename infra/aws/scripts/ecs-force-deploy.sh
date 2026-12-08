#!/usr/bin/env bash
# Register new task definition revisions and force ECS to redeploy (after image push).
set -euo pipefail
TF_DIR="$(cd "$(dirname "$0")/../terraform" && pwd)"
CLUSTER="$(terraform -chdir="$TF_DIR" output -raw ecs_cluster_name)"

for svc in api web; do
  echo "Redeploying $svc..."
  aws ecs update-service \
    --cluster "$CLUSTER" \
    --service "$svc" \
    --force-new-deployment \
    --region "${AWS_REGION:-eu-central-1}" \
    --output text >/dev/null
done

echo "Deployments started. Watch ECS console or: aws ecs wait services-stable --cluster $CLUSTER --services api web"