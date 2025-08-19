#!/bin/bash
# Usage: ./upgrade-akv2k8s.sh <namespace> [options]
#
# This script upgrades the akv2k8s Helm chart with common configuration parameters
# to avoid issues like secret cache sync timeouts and webhook authentication problems.
#
# Options:
#   --version <version>                  Specify a specific chart version (default: latest)
#   --values <values_file>               Path to values file (default: values.override.yaml in current dir)
#   --controller-only                    Install only the controller (disable webhook)
#   --webhook-only                       Install only the webhook (disable controller)
#   --pod-identity-exception <true/false> Enable/disable Pod Identity exception
#   --registry-auth <secret_name>        Image pull secret for private registry access
#   --sync-timeout <seconds>             Timeout for secret cache sync (default: 60s)
#   --log-level <level>                  Log level (default: info)
#   --debug                              Enable debug logging
#   --dry-run                            Show the helm command without executing
#
# Example: ./upgrade-akv2k8s.sh kube-system --webhook-only --pod-identity-exception true --sync-timeout 120s

set -e

# Default values
NAMESPACE=${1:-"kube-system"}
VERSION=""
VALUES_FILE="./values.override.yaml"
CONTROLLER_ENABLED="true"
WEBHOOK_ENABLED="true"
POD_IDENTITY_EXCEPTION=""
REGISTRY_AUTH=""
SYNC_TIMEOUT="60s"
LOG_LEVEL="info"
DEBUG=false
DRY_RUN=false

# Process arguments
shift || true
while [[ $# -gt 0 ]]; do
  key="$1"
  case $key in
    --version)
      VERSION="--version $2"
      shift 2
      ;;
    --values)
      VALUES_FILE="$2"
      shift 2
      ;;
    --controller-only)
      CONTROLLER_ENABLED="true"
      WEBHOOK_ENABLED="false"
      shift
      ;;
    --webhook-only)
      CONTROLLER_ENABLED="false"
      WEBHOOK_ENABLED="true"
      shift
      ;;
    --pod-identity-exception)
      POD_IDENTITY_EXCEPTION="$2"
      shift 2
      ;;
    --registry-auth)
      REGISTRY_AUTH="$2"
      shift 2
      ;;
    --sync-timeout)
      SYNC_TIMEOUT="$2"
      shift 2
      ;;
    --log-level)
      LOG_LEVEL="$2"
      shift 2
      ;;
    --debug)
      DEBUG=true
      LOG_LEVEL="debug"
      shift
      ;;
    --dry-run)
      DRY_RUN=true
      shift
      ;;
    *)
      echo "Unknown option: $1"
      exit 1
      ;;
  esac
done

# Build Helm set parameters
HELM_SETS=()

# Controller and webhook settings
HELM_SETS+=("controller.enabled=$CONTROLLER_ENABLED")
HELM_SETS+=("env_injector.enabled=$WEBHOOK_ENABLED")

# Set log level for both components
HELM_SETS+=("controller.logLevel=$LOG_LEVEL")
HELM_SETS+=("env_injector.logLevel=$LOG_LEVEL")

# Set sync timeout (helps with issue #535)
if [[ -n "$SYNC_TIMEOUT" ]]; then
  HELM_SETS+=("controller.syncTimeout=$SYNC_TIMEOUT")
fi

# Configure Pod Identity exception (helps with issue #400)
if [[ -n "$POD_IDENTITY_EXCEPTION" ]]; then
  HELM_SETS+=("addAzurePodIdentityException=$POD_IDENTITY_EXCEPTION")
fi

# Configure registry authentication (helps with issue #400)
if [[ -n "$REGISTRY_AUTH" ]]; then
  HELM_SETS+=("env_injector.webhook.imagePullSecrets[0].name=$REGISTRY_AUTH")
fi

# Build the complete Helm command
VALUES_PARAM=""
if [[ -f "$VALUES_FILE" ]]; then
  VALUES_PARAM="-f $VALUES_FILE"
else
  echo "Warning: Values file $VALUES_FILE not found. Proceeding without values file."
fi

HELM_SET_PARAMS=""
for param in "${HELM_SETS[@]}"; do
  HELM_SET_PARAMS="$HELM_SET_PARAMS --set $param"
done

HELM_CMD="helm upgrade akv2k8s spv-charts/azure-key-vault-to-kubernetes \
  --namespace $NAMESPACE \
  $VALUES_PARAM \
  $HELM_SET_PARAMS \
  $VERSION"

# Output the command for debugging
if [[ "$DEBUG" == "true" ]]; then
  echo "Executing Helm command:"
  echo "$HELM_CMD"
fi

# Execute or dry-run
if [[ "$DRY_RUN" == "true" ]]; then
  echo "Dry run mode. Command that would be executed:"
  echo "$HELM_CMD"
else
  echo "Updating Helm repositories..."
  helm repo update

  echo "Upgrading akv2k8s in namespace $NAMESPACE..."
  eval "$HELM_CMD"
  
  echo "Upgrade completed successfully!"
  
  # Verify deployment
  echo "Checking pod status..."
  if [[ "$CONTROLLER_ENABLED" == "true" ]]; then
    kubectl get pods -n "$NAMESPACE" -l app=akv2k8s-controller -o wide
  fi
  
  if [[ "$WEBHOOK_ENABLED" == "true" ]]; then
    kubectl get pods -n "$NAMESPACE" -l app=akv2k8s-env-injector -o wide
  fi
fi

