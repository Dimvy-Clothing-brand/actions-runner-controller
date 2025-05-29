# actions-runner-controller

A Kubernetes controller for managing self-hosted GitHub Actions runners.

## Overview

This repository provides a Kubernetes controller (`actions-runner-controller`) that automates the lifecycle management of self-hosted GitHub Actions runners on your Kubernetes cluster. With this controller, you can easily scale, update, and monitor your runners using Kubernetes-native tools and resources.

## Features

- **Automated Runner Management:** Create, scale, and delete runners using Kubernetes manifests.
- **Secure Registration:** Automatically registers and unregisters runners with your GitHub repositories or organizations.
- **Resource Efficiency:** Runners are managed as pods, making use of Kubernetes scheduling and resource management.
- **Custom Configuration:** Supports custom labels, environment variables, and runner configurations.
- **Observability:** Exposes Prometheus metrics for monitoring runner status and health.

## Getting Started

### Prerequisites

- Kubernetes cluster (v1.16 or later recommended)
- kubectl configured for your cluster
- GitHub personal access token with `repo` and `admin:org` permissions

### Installation

You can install `actions-runner-controller` using Helm or by applying the provided manifests.

#### Using Helm

```sh
helm repo add actions-runner-controller https://actions-runner-controller.github.io/actions-runner-controller
helm repo update
helm install actions-runner-controller actions-runner-controller/actions-runner-controller -n actions-runner-system --create-namespace
```

#### Using kubectl

```sh
kubectl apply -f https://github.com/actions/actions-runner-controller/releases/latest/download/actions-runner-controller.yaml
```

### Configuration

1. **Create a GitHub Secret:**

   Store your GitHub token as a Kubernetes secret:

   ```sh
   kubectl create secret generic controller-manager \
     -n actions-runner-system \
     --from-literal=github_token=<YOUR_GITHUB_TOKEN>
   ```

2. **Deploy a Runner:**

   Example manifest for a repository runner:

   ```yaml
   apiVersion: actions.summerwind.dev/v1alpha1
   kind: RunnerDeployment
   metadata:
     name: example-runner-deployment
     namespace: actions-runner-system
   spec:
     replicas: 2
     template:
       spec:
         repository: nodoubtz/actions-runner-controller
   ```

   Apply the manifest:

   ```sh
   kubectl apply -f runner-deployment.yaml
   ```

## Usage

- **Scaling runners:** Modify the `replicas` field in your RunnerDeployment.
- **Customizing runners:** Add environment variables, labels, or custom runner images in the `spec.template.spec`.
- **Monitoring:** Check the status of runners with `kubectl get runners -n actions-runner-system`.

## Security

- Store credentials securely using Kubernetes secrets.
- Limit the scope of GitHub tokens.
- Regularly update the controller and runner images.

## Documentation

- [Official Documentation](https://actions-runner-controller.github.io/actions-runner-controller/)
- [GitHub Actions Runner Controller FAQ](https://github.com/actions/actions-runner-controller/blob/main/docs/FAQ.md)

## Contributing

Contributions are welcome! Please read the [contributing guide](CONTRIBUTING.md) for details.

## License

This project is licensed under the MIT License.

---

**Note:** Replace `<YOUR_GITHUB_TOKEN>` with your actual GitHub token. For advanced configurations, refer to the [official documentation](https://actions-runner-controller.github.io/actions-runner-controller/).
