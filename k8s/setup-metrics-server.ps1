# Install and patch Kubernetes Metrics Server for Docker Desktop (local cluster)
$ErrorActionPreference = "Stop"

Write-Host "Applying official Metrics Server manifest..." -ForegroundColor Cyan
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml
if ($LASTEXITCODE -ne 0) {
    Write-Error "Failed to apply Metrics Server manifest. Check your network connection and Kubernetes cluster status."
    exit 1
}

Write-Host "Patching Metrics Server for local self-signed TLS..." -ForegroundColor Cyan
kubectl patch deployment metrics-server -n kube-system --type='json' -p='[{"op": "add", "path": "/spec/template/spec/containers/0/args/-", "value": "--kubelet-insecure-tls"}]'
if ($LASTEXITCODE -ne 0) {
    Write-Error "Failed to patch Metrics Server deployment."
    exit 1
}

Write-Host "Waiting for Metrics Server to be ready..." -ForegroundColor Yellow
kubectl rollout status deployment/metrics-server -n kube-system --timeout=120s
if ($LASTEXITCODE -ne 0) {
    Write-Error "Metrics Server did not become ready within the timeout."
    exit 1
}

Write-Host "Metrics Server is ready!" -ForegroundColor Green
