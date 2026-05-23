#!/usr/bin/env bash
set -e

###############################################################################
# deploy-dashboard.sh
# Builds, pushes, and deploys the security dashboard (backend + frontend)
# to AWS ECS via ECR.
#
# Usage:
#   ./deploy-dashboard.sh [--tag <image_tag>]
#
# Options:
#   --tag   Override the image tag (default: git short SHA)
###############################################################################

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ─── Configuration ───────────────────────────────────────────────────────────

AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text) || {
  echo "ERROR: Failed to retrieve AWS account ID. Ensure AWS CLI is configured."
  exit 1
}

AWS_REGION=$(aws configure get region || echo "eu-north-1")
if [ -z "$AWS_REGION" ]; then
  AWS_REGION="eu-north-1"
fi

ECR_BACKEND_REPO="security-dashboard-backend"
ECR_FRONTEND_REPO="security-dashboard-frontend"
ECR_BACKEND_URL="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${ECR_BACKEND_REPO}"
ECR_FRONTEND_URL="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${ECR_FRONTEND_REPO}"

ECS_CLUSTER="protected-wordpress-cluster"
ECS_BACKEND_SERVICE="protected-wordpress-dashboard-backend-service"
ECS_FRONTEND_SERVICE="protected-wordpress-dashboard-frontend-service"

BACKEND_DOCKERFILE="${SCRIPT_DIR}/../backend/Dockerfile"
BACKEND_CONTEXT="${SCRIPT_DIR}/../backend"
FRONTEND_DOCKERFILE="${SCRIPT_DIR}/../front/secured-wordrpress-frontend/Dockerfile"
FRONTEND_CONTEXT="${SCRIPT_DIR}/../front/secured-wordrpress-frontend"

VITE_BACKEND_URL="https://api.protectedwp.cloud/api/v1"

# ─── Parse arguments ─────────────────────────────────────────────────────────

IMAGE_TAG=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --tag)
      IMAGE_TAG="$2"
      shift 2
      ;;
    *)
      echo "ERROR: Unknown argument: $1"
      echo "Usage: $0 [--tag <image_tag>]"
      exit 1
      ;;
  esac
done

# Default tag: git short SHA
if [ -z "$IMAGE_TAG" ]; then
  IMAGE_TAG=$(git -C "$SCRIPT_DIR" rev-parse --short HEAD) || {
    echo "ERROR: Failed to get git short SHA. Are you in a git repository?"
    exit 1
  }
fi

echo "============================================"
echo " Security Dashboard Deployment"
echo "============================================"
echo " AWS Account:  ${AWS_ACCOUNT_ID}"
echo " AWS Region:   ${AWS_REGION}"
echo " Image Tag:    ${IMAGE_TAG}"
echo "============================================"
echo ""

# ─── Step 1: Authenticate Docker with ECR ────────────────────────────────────

echo ">>> Authenticating Docker with ECR..."
aws ecr get-login-password --region "${AWS_REGION}" | \
  docker login --username AWS --password-stdin "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com" || {
  echo "ERROR: Failed to authenticate with ECR"
  exit 1
}
echo "    ✓ Docker authenticated with ECR"
echo ""

# ─── Step 2: Build backend image ─────────────────────────────────────────────

echo ">>> Building backend image..."
docker build \
  -f "${BACKEND_DOCKERFILE}" \
  -t "${ECR_BACKEND_URL}:${IMAGE_TAG}" \
  -t "${ECR_BACKEND_URL}:latest" \
  "${BACKEND_CONTEXT}" || {
  echo "ERROR: Failed to build backend image"
  exit 1
}
echo "    ✓ Backend image built: ${ECR_BACKEND_REPO}:${IMAGE_TAG}"
echo ""

# ─── Step 3: Build frontend image ────────────────────────────────────────────

echo ">>> Building frontend image..."
docker build \
  -f "${FRONTEND_DOCKERFILE}" \
  --build-arg "VITE_BACKEND_URL=${VITE_BACKEND_URL}" \
  -t "${ECR_FRONTEND_URL}:${IMAGE_TAG}" \
  -t "${ECR_FRONTEND_URL}:latest" \
  "${FRONTEND_CONTEXT}" || {
  echo "ERROR: Failed to build frontend image"
  exit 1
}
echo "    ✓ Frontend image built: ${ECR_FRONTEND_REPO}:${IMAGE_TAG}"
echo ""

# ─── Step 4: Push backend image ──────────────────────────────────────────────

echo ">>> Pushing backend image to ECR..."
docker push "${ECR_BACKEND_URL}:${IMAGE_TAG}" || {
  echo "ERROR: Failed to push backend image (tag: ${IMAGE_TAG})"
  exit 1
}
docker push "${ECR_BACKEND_URL}:latest" || {
  echo "ERROR: Failed to push backend image (tag: latest)"
  exit 1
}
echo "    ✓ Backend image pushed: ${ECR_BACKEND_REPO}:${IMAGE_TAG}, ${ECR_BACKEND_REPO}:latest"
echo ""

# ─── Step 5: Push frontend image ─────────────────────────────────────────────

echo ">>> Pushing frontend image to ECR..."
docker push "${ECR_FRONTEND_URL}:${IMAGE_TAG}" || {
  echo "ERROR: Failed to push frontend image (tag: ${IMAGE_TAG})"
  exit 1
}
docker push "${ECR_FRONTEND_URL}:latest" || {
  echo "ERROR: Failed to push frontend image (tag: latest)"
  exit 1
}
echo "    ✓ Frontend image pushed: ${ECR_FRONTEND_REPO}:${IMAGE_TAG}, ${ECR_FRONTEND_REPO}:latest"
echo ""

# ─── Step 6: Force new ECS deployment ────────────────────────────────────────

echo ">>> Forcing new ECS deployment for backend service..."
aws ecs update-service \
  --cluster "${ECS_CLUSTER}" \
  --service "${ECS_BACKEND_SERVICE}" \
  --force-new-deployment \
  --region "${AWS_REGION}" \
  --no-cli-pager > /dev/null || {
  echo "ERROR: Failed to force new deployment for ${ECS_BACKEND_SERVICE}"
  exit 1
}
echo "    ✓ ECS deployment triggered: ${ECS_BACKEND_SERVICE} (tag: ${IMAGE_TAG})"
echo ""

echo ">>> Forcing new ECS deployment for frontend service..."
aws ecs update-service \
  --cluster "${ECS_CLUSTER}" \
  --service "${ECS_FRONTEND_SERVICE}" \
  --force-new-deployment \
  --region "${AWS_REGION}" \
  --no-cli-pager > /dev/null || {
  echo "ERROR: Failed to force new deployment for ${ECS_FRONTEND_SERVICE}"
  exit 1
}
echo "    ✓ ECS deployment triggered: ${ECS_FRONTEND_SERVICE} (tag: ${IMAGE_TAG})"
echo ""

# ─── Done ────────────────────────────────────────────────────────────────────

echo "============================================"
echo " Deployment complete!"
echo " Backend:  ${ECR_BACKEND_REPO}:${IMAGE_TAG}"
echo " Frontend: ${ECR_FRONTEND_REPO}:${IMAGE_TAG}"
echo " Cluster:  ${ECS_CLUSTER}"
echo "============================================"
