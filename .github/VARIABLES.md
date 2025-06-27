# GitHub Actions Variables Configuration
# This file documents the variables and secrets needed for the workflows

## Repository Variables (Configure in Settings > Secrets and variables > Actions > Variables)

### General Configuration
GO_VERSION: "1.21"
PYTHON_VERSION: "3.11"
NODE_VERSION: "20"
KUBECTL_VERSION: "1.28"
HELM_VERSION: "v3.13.0"

### Container Registry
REGISTRY: "ghcr.io"
CONTROLLER_IMAGE_NAME: "actions-runner-controller"
WEBHOOK_IMAGE_NAME: "webhook-server"
MODEL_IMAGE_NAME: "model-server"

### Deployment Configuration
STAGING_NAMESPACE: "arc-staging"
PRODUCTION_NAMESPACE: "arc-production"
MODEL_NAMESPACE: "model-serving"
MONITORING_NAMESPACE: "monitoring"

### Model Configuration
MLFLOW_EXPERIMENT_NAME: "arc-models"
MODEL_REGISTRY_BUCKET: "arc-model-registry"
DEFAULT_MODEL_VERSION: "latest"

### Monitoring
GRAFANA_URL: "https://grafana.example.com"
PROMETHEUS_URL: "https://prometheus.example.com"
ALERTMANAGER_URL: "https://alertmanager.example.com"

### Cloud Configuration
AWS_REGION: "us-west-2"
GCP_PROJECT_ID: "your-project-id"
AZURE_RESOURCE_GROUP: "arc-rg"

## Repository Secrets (Configure in Settings > Secrets and variables > Actions > Secrets)

### GitHub Authentication
GITHUB_TOKEN: "github_pat_..." # GitHub Personal Access Token for API access
GITHUB_WEBHOOK_SECRET: "your-webhook-secret" # Secret for webhook validation

### Container Registry
REGISTRY_USERNAME: "your-username" # Container registry username
REGISTRY_PASSWORD: "your-password" # Container registry password/token

### Kubernetes Clusters
STAGING_KUBECONFIG: "base64-encoded-kubeconfig" # Staging cluster config
PRODUCTION_KUBECONFIG: "base64-encoded-kubeconfig" # Production cluster config

### Cloud Provider Credentials
AWS_ACCESS_KEY_ID: "your-aws-access-key"
AWS_SECRET_ACCESS_KEY: "your-aws-secret-key"
GCP_SERVICE_ACCOUNT_KEY: "base64-encoded-service-account-json"
AZURE_CREDENTIALS: "azure-service-principal-json"

### Model Storage
MODEL_STORAGE_ACCESS_KEY: "storage-access-key"
MODEL_STORAGE_SECRET_KEY: "storage-secret-key"
MLFLOW_TRACKING_URI: "your-mlflow-server-url"
MODEL_REGISTRY_URI: "your-model-registry-url"

### Database
DATABASE_URL: "postgresql://user:pass@host:port/db"
REDIS_URL: "redis://host:port"

### Monitoring
SLACK_WEBHOOK_URL: "https://hooks.slack.com/services/..."
PAGERDUTY_TOKEN: "your-pagerduty-token"
DATADOG_API_KEY: "your-datadog-api-key"

### Security Scanning
SNYK_TOKEN: "your-snyk-token"
SONAR_TOKEN: "your-sonar-token"
CODECOV_TOKEN: "your-codecov-token"

## Environment-Specific Variables

### Development
DEV_CLUSTER_NAME: "arc-dev"
DEV_DOMAIN: "dev.arc.example.com"

### Staging
STAGING_CLUSTER_NAME: "arc-staging"
STAGING_DOMAIN: "staging.arc.example.com"

### Production
PRODUCTION_CLUSTER_NAME: "arc-production"
PRODUCTION_DOMAIN: "arc.example.com"

## Self-Hosted Runner Configuration

### Runner Registration
RUNNER_NAME_PREFIX: "arc-runner"
RUNNER_LABELS: "self-hosted,linux,x64,arc"
RUNNER_GROUP: "default"
RUNNER_ORGANIZATION: "your-org-name"
RUNNER_REPOSITORY: "your-org/your-repo"
RUNNER_ENTERPRISE: "your-enterprise-name"

### Runner Resources
RUNNER_CPU_REQUEST: "100m"
RUNNER_MEMORY_REQUEST: "256Mi"
RUNNER_CPU_LIMIT: "2000m"
RUNNER_MEMORY_LIMIT: "4Gi"
RUNNER_STORAGE_REQUEST: "10Gi"
RUNNER_STORAGE_CLASS: "gp2"

### Runner Scale Configuration
MIN_REPLICAS: "1"
MAX_REPLICAS: "10"
SCALE_UP_THRESHOLD: "0.75"
SCALE_DOWN_THRESHOLD: "0.25"
SCALE_DOWN_DELAY: "300"

### Runner Images
RUNNER_BASE_IMAGE: "summerwind/actions-runner"
RUNNER_TAG: "latest"
RUNNER_DIND_IMAGE: "summerwind/actions-runner-dind"
RUNNER_ROOTLESS_IMAGE: "summerwind/actions-runner-dind-rootless"

### Docker Configuration
DOCKER_ENABLED: "true"
DOCKER_IN_DOCKER: "false"
DOCKER_MTU: "1500"
DOCKER_REGISTRY_MIRROR: ""
PRIVILEGED_MODE: "false"

### Networking
WEBHOOK_SERVER_PORT: "8080"
WEBHOOK_TLS_PORT: "8443"
METRICS_PORT: "8080"
RUNNER_SERVICE_TYPE: "ClusterIP"

### Storage and Persistence
EPHEMERAL_RUNNERS: "true"
WORK_VOLUME_CLAIM_TEMPLATE: "true"
VOLUME_STORAGE_MEDIUM: ""
VOLUME_SIZE_LIMIT: "4Gi"

### Security
SERVICE_ACCOUNT_NAME: "actions-runner-controller"
SECURITY_CONTEXT_ENABLED: "true"
RUN_AS_USER: "1001"
RUN_AS_GROUP: "1001"
FS_GROUP: "1001"

### Node Selection
NODE_SELECTOR_OS: "linux"
NODE_SELECTOR_ARCH: "amd64"
TOLERATIONS_ENABLED: "false"
AFFINITY_RULES: ""

### Self-Hosted Runner Secrets
RUNNER_TOKEN: "your-runner-registration-token" # GitHub runner registration token
RUNNER_REGISTRATION_TOKEN: "your-registration-token" # Alternative registration token
PAT_TOKEN: "github_pat_..." # Personal Access Token for runner registration
