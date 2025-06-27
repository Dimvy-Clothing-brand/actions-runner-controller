# Self-Hosted Runners Installation and Management Guide

This guide provides comprehensive instructions for installing and managing self-hosted GitHub Actions runners using the Actions Runner Controller.

## 🚀 Quick Start

### Prerequisites

1. **Kubernetes cluster** (local or cloud-based)
2. **kubectl** configured to access your cluster
3. **Helm 3.x** installed
4. **GitHub Personal Access Token** with appropriate permissions
5. **Docker** (for local development)

### Local Development Setup

For local testing and development, use our automated setup scripts:

```bash
# 1. Set up local development environment
./scripts/setup-local-development.sh

# 2. Set your GitHub token
export GITHUB_TOKEN=ghp_xxxxxxxxxxxxxxxxxxxx

# 3. Install the controller
./scripts/install-controller-local.sh

# 4. Deploy runners
./scripts/deploy-runners-local.sh

# 5. Manage runners
./scripts/manage-runners.sh status
```

## 📋 Installation Methods

### Method 1: GitHub Actions Workflows (Recommended)

Use the pre-configured GitHub Actions workflows for automated deployment:

#### Step 1: Configure Repository Variables and Secrets

Go to your repository settings → Secrets and variables → Actions, and configure:

**Variables:**
```
STAGING_NAMESPACE=actions-runner-system
PRODUCTION_NAMESPACE=actions-runner-production
RUNNER_BASE_IMAGE=summerwind/actions-runner
RUNNER_TAG=latest
MIN_REPLICAS=1
MAX_REPLICAS=10
```

**Secrets:**
```
GITHUB_TOKEN=ghp_xxxxxxxxxxxxxxxxxxxx
STAGING_KUBECONFIG=base64-encoded-kubeconfig
PRODUCTION_KUBECONFIG=base64-encoded-kubeconfig
```

#### Step 2: Run Installation Workflow

1. Go to Actions tab in your GitHub repository
2. Select "Install Self-Hosted Runners" workflow
3. Click "Run workflow"
4. Configure options:
   - **Deployment type**: repository, organization, or enterprise
   - **Runner count**: Number of initial runners
   - **Runner labels**: Custom labels (comma-separated)
   - **Enable autoscaling**: true/false
   - **Cluster name**: staging or production

#### Step 3: Monitor Installation

The workflow will:
- Create namespace and RBAC
- Install Actions Runner Controller
- Deploy runner instances
- Configure autoscaling
- Set up monitoring

### Method 2: Manual Installation

#### Step 1: Install Prerequisites

```bash
# Install cert-manager (required)
kubectl apply -f https://github.com/cert-manager/cert-manager/releases/download/v1.13.0/cert-manager.yaml

# Wait for cert-manager to be ready
kubectl wait --for=condition=Available --timeout=300s deployment/cert-manager -n cert-manager
```

#### Step 2: Create Namespace and Secrets

```bash
# Create namespace
kubectl create namespace actions-runner-system

# Create GitHub authentication secret
kubectl create secret generic controller-manager \
    -n actions-runner-system \
    --from-literal=github_token="$GITHUB_TOKEN"
```

#### Step 3: Install Actions Runner Controller

```bash
# Add Helm repository
helm repo add actions-runner-controller https://actions-runner-controller.github.io/actions-runner-controller
helm repo update

# Install controller
helm upgrade --install arc \
    --namespace actions-runner-system \
    --create-namespace \
    --wait \
    --set authSecret.create=false \
    --set authSecret.name=controller-manager \
    --set logLevel=info \
    --set replicaCount=1 \
    actions-runner-controller/actions-runner-controller
```

#### Step 4: Deploy Runners

Create a runner deployment manifest:

```yaml
# runner-deployment.yaml
apiVersion: actions.summerwind.dev/v1alpha1
kind: RunnerDeployment
metadata:
  name: github-runners
  namespace: actions-runner-system
spec:
  replicas: 2
  template:
    spec:
      repository: your-org/your-repo  # or use 'organization: your-org'
      labels:
        - self-hosted
        - linux
        - x64
      image: summerwind/actions-runner:latest
      dockerdWithinRunnerContainer: true
      resources:
        limits:
          cpu: "1.0"
          memory: "2Gi"
        requests:
          cpu: "0.5"
          memory: "1Gi"
---
apiVersion: actions.summerwind.dev/v1alpha1
kind: HorizontalRunnerAutoscaler
metadata:
  name: github-runners-autoscaler
  namespace: actions-runner-system
spec:
  scaleTargetRef:
    name: github-runners
  minReplicas: 1
  maxReplicas: 10
  metrics:
  - type: PercentageRunnersBusy
    scaleUpThreshold: '0.75'
    scaleDownThreshold: '0.25'
    scaleUpFactor: '2'
    scaleDownFactor: '0.5'
```

Apply the manifest:
```bash
kubectl apply -f runner-deployment.yaml
```

## 🔧 Management Operations

### Using Management Scripts

The `manage-runners.sh` script provides common management operations:

```bash
# Show overall status
./scripts/manage-runners.sh status

# List all runner deployments
./scripts/manage-runners.sh list

# Scale runners
./scripts/manage-runners.sh scale github-runners 5

# View logs
./scripts/manage-runners.sh logs github-runners

# Restart runners
./scripts/manage-runners.sh restart github-runners

# Monitor continuously
./scripts/manage-runners.sh monitor

# Delete deployment
./scripts/manage-runners.sh delete github-runners
```

### Using GitHub Actions Workflows

Use the "Manage Self-Hosted Runners" workflow for remote management:

1. Go to Actions tab → "Manage Self-Hosted Runners"
2. Click "Run workflow"
3. Select action: scale-up, scale-down, restart, update, delete, or status
4. Specify runner count and deployment name
5. Choose target cluster

### Using kubectl Commands

Direct kubectl commands for advanced management:

```bash
# View all resources
kubectl get all -n actions-runner-system

# Check runner deployments
kubectl get runnerdeployments -n actions-runner-system

# View runner pods
kubectl get pods -l app.kubernetes.io/name=actions-runner -n actions-runner-system

# Check autoscaler status
kubectl get horizontalrunnerautoscalers -n actions-runner-system

# View logs from a specific runner
kubectl logs <pod-name> -n actions-runner-system

# Scale deployment
kubectl scale runnerdeployment github-runners --replicas=5 -n actions-runner-system

# Delete deployment
kubectl delete runnerdeployment github-runners -n actions-runner-system
```

## 📊 Monitoring and Troubleshooting

### Health Checks

Check controller health:
```bash
kubectl get deployments -n actions-runner-system
kubectl logs deployment/arc-actions-runner-controller -n actions-runner-system
```

Check runner health:
```bash
kubectl get pods -l app.kubernetes.io/name=actions-runner -n actions-runner-system
kubectl describe pod <runner-pod-name> -n actions-runner-system
```

### Common Issues

#### 1. Runners not registering
- Verify GitHub token has correct permissions
- Check repository/organization spelling
- Review controller logs for authentication errors

#### 2. Pods stuck in Pending state
- Check node resources (CPU/memory)
- Verify image pull permissions
- Check node selectors and tolerations

#### 3. Autoscaling not working
- Verify HorizontalRunnerAutoscaler is created
- Check metrics and thresholds
- Review controller logs for scaling decisions

### Logs and Debugging

```bash
# Controller logs
kubectl logs -f deployment/arc-actions-runner-controller -n actions-runner-system

# Runner logs
kubectl logs -f <runner-pod> -n actions-runner-system

# Events
kubectl get events -n actions-runner-system --sort-by='.lastTimestamp'

# Describe resources for detailed info
kubectl describe runnerdeployment <name> -n actions-runner-system
kubectl describe pod <pod-name> -n actions-runner-system
```

## 🔐 Security Configuration

### GitHub Token Permissions

Your GitHub Personal Access Token needs these permissions:

**For Repository-level runners:**
- `repo` (Full control of private repositories)

**For Organization-level runners:**
- `admin:org` (Full control of orgs and teams)
- `repo` (Full control of private repositories)

**For Enterprise-level runners:**
- `admin:enterprise` (Full control of enterprises)

### RBAC Configuration

The installation automatically creates appropriate RBAC:
- ServiceAccount for the controller
- ClusterRole with necessary permissions
- RoleBindings for namespace access

### Network Security

Consider these security measures:
- Use network policies to restrict pod communication
- Configure ingress rules if webhooks are needed
- Use private container registries
- Enable pod security standards

## 🚢 Production Deployment

### High Availability Setup

For production, consider:

1. **Multiple controller replicas:**
```yaml
replicaCount: 2
```

2. **Resource limits:**
```yaml
resources:
  limits:
    cpu: 500m
    memory: 1Gi
  requests:
    cpu: 200m
    memory: 512Mi
```

3. **Node affinity:**
```yaml
nodeSelector:
  node-type: runner-nodes
tolerations:
- key: "dedicated"
  operator: "Equal"
  value: "runners"
  effect: "NoSchedule"
```

### Scaling Configuration

Configure autoscaling based on your needs:

```yaml
metrics:
- type: PercentageRunnersBusy
  scaleUpThreshold: '0.80'    # Scale up when 80% busy
  scaleDownThreshold: '0.20'  # Scale down when 20% busy
  scaleUpFactor: '1.5'        # Increase by 50%
  scaleDownFactor: '0.7'      # Decrease by 30%
```

### Monitoring Setup

Deploy monitoring stack:
- Prometheus for metrics collection
- Grafana for visualization
- AlertManager for notifications

## 📚 Additional Resources

- [Actions Runner Controller Documentation](https://github.com/actions-runner-controller/actions-runner-controller)
- [GitHub Actions Documentation](https://docs.github.com/en/actions)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Helm Documentation](https://helm.sh/docs/)

## 🆘 Support

If you encounter issues:

1. Check the troubleshooting section above
2. Review logs using the provided commands
3. Consult the GitHub Actions Runner Controller documentation
4. Open an issue in the repository with:
   - Error messages and logs
   - Configuration details
   - Steps to reproduce

## 🔄 Updates and Maintenance

### Updating the Controller

```bash
# Update Helm repository
helm repo update

# Upgrade controller
helm upgrade arc actions-runner-controller/actions-runner-controller \
    --namespace actions-runner-system \
    --reuse-values
```

### Updating Runners

Use the management workflow or update the runner image:

```bash
kubectl patch runnerdeployment github-runners \
    -n actions-runner-system \
    -p '{"spec":{"template":{"spec":{"image":"summerwind/actions-runner:v2.300.0"}}}}'
```

### Backup and Recovery

Backup important configurations:
```bash
kubectl get runnerdeployments -n actions-runner-system -o yaml > runner-deployments-backup.yaml
kubectl get horizontalrunnerautoscalers -n actions-runner-system -o yaml > autoscalers-backup.yaml
```

This completes the comprehensive installation and management guide for self-hosted GitHub Actions runners!
