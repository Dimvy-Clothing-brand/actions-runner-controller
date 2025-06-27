#!/bin/bash

# Setup script for local development and testing of self-hosted runners
# This script installs required tools and provides local testing capabilities

set -e

echo "🚀 Setting up local development environment for Actions Runner Controller"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${GREEN}✓${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

print_error() {
    echo -e "${RED}✗${NC} $1"
}

# Check if running as root
if [[ $EUID -eq 0 ]]; then
   print_error "This script should not be run as root"
   exit 1
fi

# Create local bin directory if it doesn't exist
mkdir -p "$HOME/.local/bin"
export PATH="$HOME/.local/bin:$PATH"

# Install kubectl if not present
if ! command -v kubectl &> /dev/null; then
    print_status "Installing kubectl..."
    KUBECTL_VERSION="v1.28.0"
    curl -LO "https://dl.k8s.io/release/$KUBECTL_VERSION/bin/linux/amd64/kubectl"
    chmod +x kubectl
    mv kubectl "$HOME/.local/bin/"
else
    print_status "kubectl is already installed"
fi

# Install helm if not present
if ! command -v helm &> /dev/null; then
    print_status "Installing Helm..."
    curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
    mv /usr/local/bin/helm "$HOME/.local/bin/" 2>/dev/null || true
else
    print_status "Helm is already installed"
fi

# Install kind (Kubernetes in Docker) for local testing
if ! command -v kind &> /dev/null; then
    print_status "Installing kind for local Kubernetes testing..."
    # For AMD64 / x86_64
    [ $(uname -m) = x86_64 ] && curl -Lo ./kind https://kind.sigs.k8s.io/dl/v0.20.0/kind-linux-amd64
    # For ARM64
    [ $(uname -m) = aarch64 ] && curl -Lo ./kind https://kind.sigs.k8s.io/dl/v0.20.0/kind-linux-arm64
    chmod +x ./kind
    mv ./kind "$HOME/.local/bin/"
else
    print_status "kind is already installed"
fi

# Verify installations
echo ""
echo "🔍 Verifying installations:"
kubectl version --client || print_error "kubectl installation failed"
helm version || print_error "helm installation failed"
kind version || print_error "kind installation failed"
docker version --format '{{.Client.Version}}' || print_error "docker is not available"

echo ""
print_status "Development environment setup complete!"

# Create a local kind cluster for testing
echo ""
echo "🏗️  Setting up local Kubernetes cluster for testing..."

# Check if cluster already exists
if kind get clusters | grep -q "arc-local"; then
    print_warning "Local cluster 'arc-local' already exists"
    echo "To recreate it, run: kind delete cluster --name arc-local"
else
    # Create kind cluster with specific configuration
    cat > /tmp/kind-config.yaml << EOF
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
name: arc-local
nodes:
- role: control-plane
  kubeadmConfigPatches:
  - |
    kind: InitConfiguration
    nodeRegistration:
      kubeletExtraArgs:
        node-labels: "ingress-ready=true"
  extraPortMappings:
  - containerPort: 80
    hostPort: 80
    protocol: TCP
  - containerPort: 443
    hostPort: 443
    protocol: TCP
- role: worker
- role: worker
EOF

    print_status "Creating local Kubernetes cluster..."
    kind create cluster --config /tmp/kind-config.yaml
    
    # Set kubectl context
    kubectl cluster-info --context kind-arc-local
    print_status "Local cluster created successfully!"
fi

# Add Actions Runner Controller Helm repository
echo ""
print_status "Adding Actions Runner Controller Helm repository..."
helm repo add actions-runner-controller https://actions-runner-controller.github.io/actions-runner-controller
helm repo update

echo ""
print_status "Setup complete! 🎉"
echo ""
echo "Next steps:"
echo "1. Configure your GitHub token: export GITHUB_TOKEN=your_token_here"
echo "2. Install the controller: ./scripts/install-controller-local.sh"
echo "3. Deploy runners: ./scripts/deploy-runners-local.sh"
echo ""
echo "Available commands:"
echo "  - kubectl get pods -A                    # View all pods"
echo "  - kubectl logs -f deployment/controller  # View controller logs"
echo "  - kind delete cluster --name arc-local   # Delete test cluster"
