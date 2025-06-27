#!/bin/bash

# Local installation script for Actions Runner Controller
# This script installs the controller in a local kind cluster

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

# Check prerequisites
if ! command -v kubectl &> /dev/null; then
    print_error "kubectl is not installed. Run ./scripts/setup-local-development.sh first"
    exit 1
fi

if ! command -v helm &> /dev/null; then
    print_error "helm is not installed. Run ./scripts/setup-local-development.sh first"
    exit 1
fi

if [[ -z "$GITHUB_TOKEN" ]]; then
    print_error "GITHUB_TOKEN environment variable is not set"
    print_info "Please set your GitHub Personal Access Token:"
    print_info "export GITHUB_TOKEN=ghp_xxxxxxxxxxxx"
    exit 1
fi

# Configuration
NAMESPACE=${NAMESPACE:-"actions-runner-system"}
CONTROLLER_VERSION=${CONTROLLER_VERSION:-"0.27.4"}
GITHUB_CONFIG_URL=${GITHUB_CONFIG_URL:-"https://github.com/$USER"}

echo "🚀 Installing Actions Runner Controller locally"
echo ""
print_info "Configuration:"
print_info "  Namespace: $NAMESPACE"
print_info "  Controller Version: $CONTROLLER_VERSION"
print_info "  GitHub Config URL: $GITHUB_CONFIG_URL"
echo ""

# Ensure we're using the right context
kubectl config use-context kind-arc-local || {
    print_error "Local cluster 'arc-local' not found. Run ./scripts/setup-local-development.sh first"
    exit 1
}

# Create namespace
print_status "Creating namespace '$NAMESPACE'..."
kubectl create namespace "$NAMESPACE" --dry-run=client -o yaml | kubectl apply -f -

# Create GitHub secret
print_status "Creating GitHub authentication secret..."
kubectl create secret generic controller-manager \
    -n "$NAMESPACE" \
    --from-literal=github_token="$GITHUB_TOKEN" \
    --dry-run=client -o yaml | kubectl apply -f -

# Install cert-manager (required for webhooks)
print_status "Installing cert-manager..."
kubectl apply -f https://github.com/cert-manager/cert-manager/releases/download/v1.13.0/cert-manager.yaml

# Wait for cert-manager to be ready
print_status "Waiting for cert-manager to be ready..."
kubectl wait --for=condition=Available --timeout=300s deployment/cert-manager -n cert-manager
kubectl wait --for=condition=Available --timeout=300s deployment/cert-manager-cainjector -n cert-manager
kubectl wait --for=condition=Available --timeout=300s deployment/cert-manager-webhook -n cert-manager

# Install Actions Runner Controller
print_status "Installing Actions Runner Controller..."
helm upgrade --install arc \
    --namespace "$NAMESPACE" \
    --create-namespace \
    --wait \
    --version "$CONTROLLER_VERSION" \
    --set authSecret.create=false \
    --set authSecret.name=controller-manager \
    --set logLevel=debug \
    --set replicaCount=1 \
    actions-runner-controller/actions-runner-controller

# Verify installation
print_status "Verifying installation..."
kubectl wait --for=condition=Available --timeout=300s deployment/arc-actions-runner-controller -n "$NAMESPACE"

# Show status
echo ""
print_status "Actions Runner Controller installed successfully! 🎉"
echo ""
print_info "Checking status:"
kubectl get pods -n "$NAMESPACE"
echo ""
kubectl get deployments -n "$NAMESPACE"
echo ""

print_info "To view logs:"
print_info "  kubectl logs -f deployment/arc-actions-runner-controller -n $NAMESPACE"
echo ""

print_info "Next step: Deploy runners with ./scripts/deploy-runners-local.sh"
