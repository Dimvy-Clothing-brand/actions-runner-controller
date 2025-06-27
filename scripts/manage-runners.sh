#!/bin/bash

# Management script for self-hosted runners
# This script provides common management operations for deployed runners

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

show_help() {
    echo "Usage: $0 <command> [options]"
    echo ""
    echo "Commands:"
    echo "  status                    Show status of all runners"
    echo "  list                      List all runner deployments"
    echo "  logs <runner-name>        Show logs for a specific runner"
    echo "  scale <runner-name> <n>   Scale runner deployment to n replicas"
    echo "  restart <runner-name>     Restart runner deployment"
    echo "  delete <runner-name>      Delete runner deployment"
    echo "  describe <runner-name>    Describe runner deployment"
    echo "  events                    Show recent events"
    echo "  monitor                   Start monitoring (press Ctrl+C to stop)"
    echo ""
    echo "Environment variables:"
    echo "  NAMESPACE                 Kubernetes namespace (default: actions-runner-system)"
    echo ""
    echo "Examples:"
    echo "  $0 status"
    echo "  $0 scale local-runner 5"
    echo "  $0 logs local-runner"
    echo "  NAMESPACE=arc-staging $0 list"
}

check_prerequisites() {
    if ! command -v kubectl &> /dev/null; then
        print_error "kubectl is not installed"
        exit 1
    fi
    
    if ! kubectl get namespace "$NAMESPACE" &>/dev/null; then
        print_error "Namespace '$NAMESPACE' not found"
        exit 1
    fi
}

show_status() {
    print_info "📊 Runner Status Overview"
    echo ""
    
    print_info "Controller status:"
    kubectl get deployments -n "$NAMESPACE" -l app.kubernetes.io/name=actions-runner-controller
    echo ""
    
    print_info "Runner deployments:"
    kubectl get runnerdeployments -n "$NAMESPACE" 2>/dev/null || print_warning "No runner deployments found"
    echo ""
    
    print_info "Runner pods:"
    kubectl get pods -l app.kubernetes.io/name=actions-runner -n "$NAMESPACE" 2>/dev/null || print_warning "No runner pods found"
    echo ""
    
    print_info "Autoscalers:"
    kubectl get horizontalrunnerautoscalers -n "$NAMESPACE" 2>/dev/null || print_warning "No autoscalers found"
}

list_runners() {
    print_info "📋 Runner Deployments"
    kubectl get runnerdeployments -n "$NAMESPACE" -o wide 2>/dev/null || print_warning "No runner deployments found"
}

show_logs() {
    local runner_name="$1"
    if [[ -z "$runner_name" ]]; then
        print_error "Runner name is required"
        echo "Usage: $0 logs <runner-name>"
        exit 1
    fi
    
    print_info "📜 Logs for runner: $runner_name"
    
    # Try to find pods for this runner
    local pods=$(kubectl get pods -l "app.kubernetes.io/instance=$runner_name" -n "$NAMESPACE" -o jsonpath='{.items[*].metadata.name}' 2>/dev/null)
    
    if [[ -z "$pods" ]]; then
        print_warning "No pods found for runner '$runner_name'"
        print_info "Available runners:"
        kubectl get runnerdeployments -n "$NAMESPACE" 2>/dev/null || echo "None"
        exit 1
    fi
    
    # Show logs from the first pod
    local first_pod=$(echo $pods | cut -d' ' -f1)
    print_info "Showing logs from pod: $first_pod"
    kubectl logs -f "$first_pod" -n "$NAMESPACE"
}

scale_runner() {
    local runner_name="$1"
    local replicas="$2"
    
    if [[ -z "$runner_name" || -z "$replicas" ]]; then
        print_error "Runner name and replica count are required"
        echo "Usage: $0 scale <runner-name> <replicas>"
        exit 1
    fi
    
    if ! [[ "$replicas" =~ ^[0-9]+$ ]]; then
        print_error "Replica count must be a number"
        exit 1
    fi
    
    print_info "🔧 Scaling runner '$runner_name' to $replicas replicas"
    kubectl scale runnerdeployment "$runner_name" --replicas="$replicas" -n "$NAMESPACE"
    
    print_status "Waiting for scaling to complete..."
    kubectl wait --for=condition=Available --timeout=120s deployment/"$runner_name" -n "$NAMESPACE" || {
        print_warning "Scaling did not complete within 2 minutes"
    }
    
    print_status "Current status:"
    kubectl get runnerdeployment "$runner_name" -n "$NAMESPACE"
}

restart_runner() {
    local runner_name="$1"
    
    if [[ -z "$runner_name" ]]; then
        print_error "Runner name is required"
        echo "Usage: $0 restart <runner-name>"
        exit 1
    fi
    
    print_info "🔄 Restarting runner: $runner_name"
    kubectl rollout restart deployment/"$runner_name" -n "$NAMESPACE"
    
    print_status "Waiting for restart to complete..."
    kubectl rollout status deployment/"$runner_name" -n "$NAMESPACE"
    
    print_status "Restart completed successfully!"
}

delete_runner() {
    local runner_name="$1"
    
    if [[ -z "$runner_name" ]]; then
        print_error "Runner name is required"
        echo "Usage: $0 delete <runner-name>"
        exit 1
    fi
    
    print_warning "⚠️  This will permanently delete runner deployment '$runner_name'"
    read -p "Are you sure? (y/N): " -n 1 -r
    echo
    
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_info "Operation cancelled"
        exit 0
    fi
    
    print_info "🗑️  Deleting runner deployment: $runner_name"
    kubectl delete runnerdeployment "$runner_name" -n "$NAMESPACE" || print_warning "Runner deployment not found"
    
    # Also try to delete the autoscaler
    kubectl delete horizontalrunnerautoscaler "${runner_name}-autoscaler" -n "$NAMESPACE" 2>/dev/null || true
    
    print_status "Runner deployment deleted successfully!"
}

describe_runner() {
    local runner_name="$1"
    
    if [[ -z "$runner_name" ]]; then
        print_error "Runner name is required"
        echo "Usage: $0 describe <runner-name>"
        exit 1
    fi
    
    print_info "📋 Describing runner: $runner_name"
    kubectl describe runnerdeployment "$runner_name" -n "$NAMESPACE"
}

show_events() {
    print_info "📅 Recent Events"
    kubectl get events -n "$NAMESPACE" --sort-by='.lastTimestamp' | tail -20
}

monitor_runners() {
    print_info "👀 Monitoring runners (press Ctrl+C to stop)"
    echo ""
    
    while true; do
        clear
        echo "$(date): Runner Status"
        echo "========================"
        
        kubectl get runnerdeployments -n "$NAMESPACE" 2>/dev/null || echo "No deployments"
        echo ""
        kubectl get pods -l app.kubernetes.io/name=actions-runner -n "$NAMESPACE" 2>/dev/null || echo "No pods"
        echo ""
        echo "Press Ctrl+C to stop monitoring"
        
        sleep 10
    done
}

# Main script logic
case "${1:-}" in
    "status")
        check_prerequisites
        show_status
        ;;
    "list")
        check_prerequisites
        list_runners
        ;;
    "logs")
        check_prerequisites
        show_logs "$2"
        ;;
    "scale")
        check_prerequisites
        scale_runner "$2" "$3"
        ;;
    "restart")
        check_prerequisites
        restart_runner "$2"
        ;;
    "delete")
        check_prerequisites
        delete_runner "$2"
        ;;
    "describe")
        check_prerequisites
        describe_runner "$2"
        ;;
    "events")
        check_prerequisites
        show_events
        ;;
    "monitor")
        check_prerequisites
        monitor_runners
        ;;
    "help"|"-h"|"--help")
        show_help
        ;;
    "")
        print_error "No command provided"
        show_help
        exit 1
        ;;
    *)
        print_error "Unknown command: $1"
        show_help
        exit 1
        ;;
esac
