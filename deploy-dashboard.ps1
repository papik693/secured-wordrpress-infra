#Requires -Version 5.1
param(
    [string]$Tag = ""
)

$ErrorActionPreference = "Stop"
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path

# Configuration
$AwsAccountId = (aws sts get-caller-identity --query Account --output text).Trim()
$AwsRegion = "eu-west-1"

$EcrBackendRepo = "security-dashboard-backend"
$EcrFrontendRepo = "security-dashboard-frontend"
$EcrBackendUrl = "$AwsAccountId.dkr.ecr.$AwsRegion.amazonaws.com/$EcrBackendRepo"
$EcrFrontendUrl = "$AwsAccountId.dkr.ecr.$AwsRegion.amazonaws.com/$EcrFrontendRepo"

$EcsCluster = "protected-wordpress-cluster"
$EcsBackendService = "protected-wordpress-dashboard-backend-service"
$EcsFrontendService = "protected-wordpress-dashboard-frontend-service"

$BackendContext = Resolve-Path (Join-Path $ScriptDir "..\backend")
$FrontendContext = Resolve-Path (Join-Path $ScriptDir "..\front\secured-wordrpress-frontend")

$ViteBackendUrl = "https://api.protectedwp.cloud/api/v1"

# Resolve image tag
if (-not $Tag) {
    $GitDir = Join-Path $ScriptDir "..\backend"
    if (Test-Path (Join-Path $GitDir ".git")) {
        $Tag = (git -C $GitDir rev-parse --short HEAD).Trim()
    } else {
        $Tag = "deploy-" + (Get-Date -Format "yyyyMMdd-HHmmss")
    }
}

Write-Host "============================================"
Write-Host " Security Dashboard Deployment"
Write-Host " Account: $AwsAccountId"
Write-Host " Region:  $AwsRegion"
Write-Host " Tag:     $Tag"
Write-Host "============================================"

# Step 1: ECR Login
Write-Host "`n[Step 1] Authenticating Docker with ECR..."
aws ecr get-login-password --region $AwsRegion | docker login --username AWS --password-stdin "$AwsAccountId.dkr.ecr.$AwsRegion.amazonaws.com"
if ($LASTEXITCODE -ne 0) { Write-Error "Failed to authenticate with ECR"; exit 1 }

# Step 2: Build backend
Write-Host "`n[Step 2] Building backend image..."
$backendTag = "${EcrBackendUrl}:${Tag}"
$backendLatest = "${EcrBackendUrl}:latest"
docker build -t $backendTag -t $backendLatest "$BackendContext"
if ($LASTEXITCODE -ne 0) { Write-Error "Failed to build backend image"; exit 1 }

# Step 3: Build frontend
Write-Host "`n[Step 3] Building frontend image..."
$frontendTag = "${EcrFrontendUrl}:${Tag}"
$frontendLatest = "${EcrFrontendUrl}:latest"
docker build --build-arg "VITE_BACKEND_URL=$ViteBackendUrl" -t $frontendTag -t $frontendLatest "$FrontendContext"
if ($LASTEXITCODE -ne 0) { Write-Error "Failed to build frontend image"; exit 1 }

# Step 4: Push backend
Write-Host "`n[Step 4] Pushing backend image..."
docker push $backendTag
if ($LASTEXITCODE -ne 0) { Write-Error "Failed to push backend:$Tag"; exit 1 }
docker push $backendLatest
if ($LASTEXITCODE -ne 0) { Write-Error "Failed to push backend:latest"; exit 1 }

# Step 5: Push frontend
Write-Host "`n[Step 5] Pushing frontend image..."
docker push $frontendTag
if ($LASTEXITCODE -ne 0) { Write-Error "Failed to push frontend:$Tag"; exit 1 }
docker push $frontendLatest
if ($LASTEXITCODE -ne 0) { Write-Error "Failed to push frontend:latest"; exit 1 }

# Step 6: Force ECS redeployment
Write-Host "`n[Step 6] Forcing ECS redeployment..."
aws ecs update-service --cluster $EcsCluster --service $EcsBackendService --force-new-deployment --region $AwsRegion --no-cli-pager | Out-Null
if ($LASTEXITCODE -ne 0) { Write-Error "Failed to redeploy $EcsBackendService"; exit 1 }
Write-Host "  Backend service redeployed"

aws ecs update-service --cluster $EcsCluster --service $EcsFrontendService --force-new-deployment --region $AwsRegion --no-cli-pager | Out-Null
if ($LASTEXITCODE -ne 0) { Write-Error "Failed to redeploy $EcsFrontendService"; exit 1 }
Write-Host "  Frontend service redeployed"

Write-Host "`n Done! Images: $Tag"
