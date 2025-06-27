#!/bin/bash

# Local runner deployment script
# This script deploys self-hosted runners to a local kind cluster

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

print_status() { echo -e "${GREEN}✓${NC} $1"; }
print_warning() { echo -e "${YELLOW}⚠${NC} $1"; }
print_error() { echo -e "${RED}✗${NC} $1"; }
print_info() { echo -e "${BLUE}ℹ${NC} $1"; }

# Configuration
NAMESPACE=${NAMESPACE:-"actions-runner-system"}
RUNNER_NAME=${RUNNER_NAME:-"local-runner"}
REPLICAS=${REPLICAS:-"2"}
RUNNER_LABELS=${RUNNER_LABELS:-"self-hosted,linux,x64,local"}
REPOSITORY=${REPOSITORY:-"$USER/test-repo"}
ORGANIZATION=${ORGANIZATION:-""}

echo "🏃 Deploying Self-Hosted Runners locally"
echo ""
print_info "Configuration:"
print_info "  Namespace: $NAMESPACE"
print_info "  Runner Name: $RUNNER_NAME"
print_info "  Replicas: $REPLICAS"
print_info "  Labels: $RUNNER_LABELS"
if [[ -n "$ORGANIZATION" ]]; then
    print_info "  Organization: $ORGANIZATION"
else
    print_info "  Repository: $REPOSITORY"
fi
echo ""

# Check if controller is running
if ! kubectl get deployment arc-actions-runner-controller -n "$NAMESPACE" &>/dev/null; then
    print_error "Actions Runner Controller not found. Run ./scripts/install-controller-local.sh first"
    exit 1
fi

# Create runner deployment manifest
print_status "Creating runner deployment manifest..."

if [[ -n "$ORGANIZATION" ]]; then
    # Organization-level runners
    cat > /tmp/runner-deployment.yaml << EOF
apiVersion: actions.summerwind.dev/v1alpha1
kind: RunnerDeployment
metadata:
  name: $RUNNER_NAME
  namespace: $NAMESPACE
spec:
  replicas: $REPLICAS
  template:
    spec:
      organization: $ORGANIZATION
      labels:
        - $(echo "$RUNNER_LABELS" | tr ',' '\n' | sed 's/^/        - /' | tr -d ' ')
      image: summerwind/actions-runner:latest
      dockerdWithinRunnerContainer: true
      resources:
        limits:
          cpu: "1.0"
          memory: "2Gi"
        requests:
          cpu: "0.5"
          memory: "1Gi"
      env:
        - name: DOCKER_HOST
          value: tcp://localhost:2376
        - name: DOCKER_TLS_VERIFY
          value: "1"
        - name: DOCKER_CERT_PATH
          value: /certs/client
      nodeSelector:
        kubernetes.io/os: linux
      tolerations:
        - effect: NoSchedule
          key: kubernetes.io/arch
          operator: Equal
          value: arm64
---
apiVersion: actions.summerwind.dev/v1alpha1
kind: HorizontalRunnerAutoscaler
metadata:
  name: $RUNNER_NAME-autoscaler
  namespace: $NAMESPACE
spec:
  scaleTargetRef:
    name: $RUNNER_NAME
  minReplicas: 1
  maxReplicas: 5
  metrics:
  - type: PercentageRunnersBusy
    scaleUpThreshold: '0.75'
    scaleDownThreshold: '0.25'
    scaleUpFactor: '2'
    scaleDownFactor: '0.5'
EOF
else
    # Repository-level runners
    cat > /tmp/runner-deployment.yaml << EOF
apiVersion: actions.summerwind.dev/v1alpha1
kind: RunnerDeployment
metadata:
  name: $RUNNER_NAME
  namespace: $NAMESPACE
spec:
  replicas: $REPLICAS
  template:
    spec:
      repository: $REPOSITORY
      labels:
        - $(echo "$RUNNER_LABELS" | tr ',' '\n' | sed 's/^/        - /' | tr -d ' ')
      image: summerwind/actions-runner:latest
      dockerdWithinRunnerContainer: true
      resources:
        limits:
          cpu: "1.0"
          memory: "2Gi"
        requests:
          cpu: "0.5"
          memory: "1Gi"
      env:
        - name: DOCKER_HOST
          value: tcp://localhost:2376
        - name: DOCKER_TLS_VERIFY
          value: "1"
        - name: DOCKER_CERT_PATH
          value: /certs/client
      nodeSelector:
        kubernetes.io/os: linux
      tolerations:
        - effect: NoSchedule
          key: kubernetes.io/arch
          operator: Equal
          value: arm64
---
apiVersion: actions.summerwind.dev/v1alpha1
kind: HorizontalRunnerAutoscaler
metadata:
  name: $RUNNER_NAME-autoscaler
  namespace: $NAMESPACE
spec:
  scaleTargetRef:
    name: $RUNNER_NAME
  minReplicas: 1
  maxReplicas: 5
  metrics:
  - type: PercentageRunnersBusy
    scaleUpThreshold: '0.75'
    scaleDownThreshold: '0.25'
    scaleUpFactor: '2'
    scaleDownFactor: '0.5'
EOF
fi

# Apply the manifest
print_status "Deploying runners..."
kubectl apply -f /tmp/runner-deployment.yaml

# Wait for deployment
print_status "Waiting for runner deployment to be ready..."
kubectl wait --for=condition=Available --timeout=300s deployment/"$RUNNER_NAME" -n "$NAMESPACE" || {
    print_warning "Deployment did not become ready within 5 minutes. Checking status..."
    kubectl describe deployment/"$RUNNER_NAME" -n "$NAMESPACE"
}

# Show status
echo ""
print_status "Self-hosted runners deployed successfully! 🎉"
echo ""
print_info "Deployment status:"
kubectl get runnerdeployments -n "$NAMESPACE"
echo ""
print_info "Runner pods:"
kubectl get pods -l app.kubernetes.io/name=actions-runner -n "$NAMESPACE"
echo ""
print_info "Autoscaler status:"
kubectl get horizontalrunnerautoscalers -n "$NAMESPACE"
echo ""

# Show logs from one of the runners
RUNNER_POD=$(kubectl get pods -l app.kubernetes.io/name=actions-runner -n "$NAMESPACE" -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || echo "")
if [[ -n "$RUNNER_POD" ]]; then
    print_info "Sample runner logs (from $RUNNER_POD):"
    kubectl logs "$RUNNER_POD" -n "$NAMESPACE" --tail=10 || print_warning "Could not retrieve logs"
fi

echo ""
print_info "Management commands:"
print_info "  kubectl get runnerdeployments -n $NAMESPACE                    # View deployments"
print_info "  kubectl get pods -l app.kubernetes.io/name=actions-runner -n $NAMESPACE  # View runner pods"
print_info "  kubectl logs -f <pod-name> -n $NAMESPACE                       # View logs"
print_info "  kubectl scale runnerdeployment $RUNNER_NAME --replicas=5 -n $NAMESPACE   # Scale runners"
print_info "  kubectl delete runnerdeployment $RUNNER_NAME -n $NAMESPACE     # Delete deployment"

echo ""
print_status "Runners are now ready to accept GitHub Actions jobs!"

# Clean up
rm -f /tmp/runner-deployment.yaml
