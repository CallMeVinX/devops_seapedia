# Load Test Script to trigger HPA Autoscaling on SeaPedia Backend
Write-Host "Starting HPA Load Generator inside Kubernetes (namespace: seapedia)..." -ForegroundColor Cyan

kubectl run seapedia-load-gen -n seapedia --image=busybox:1.36 --restart=Never -- /bin/sh -c "
  for i in 1 2 3 4 5 6 7 8 9 10; do
    (while true; do wget -q -O- http://seapedia-backend-container.seapedia.svc.cluster.local:8000/api/health > /dev/null 2>&1; done) &
  done
  wait
"

Write-Host "Load generator started! Monitoring HPA status (Press Ctrl+C to stop load test)..." -ForegroundColor Yellow
try {
    kubectl get hpa -n seapedia -w
} finally {
    Write-Host "`nStopping load generator..." -ForegroundColor Cyan
    kubectl delete pod seapedia-load-gen -n seapedia --ignore-not-found --now
    Write-Host "Load generator stopped. Pods will automatically scale back down to 2 replicas." -ForegroundColor Green
}
