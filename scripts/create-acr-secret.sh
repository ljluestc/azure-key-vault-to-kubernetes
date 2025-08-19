#!/bin/bash
# Usage: ./create-acr-secret.sh <acr-name> <namespace> <service-principal-id> <service-principal-password>
set -e

ACR_NAME=$1
NAMESPACE=$2
SP_ID=$3
SP_PASS=$4

kubectl create secret docker-registry acr-secret \
  --namespace "$NAMESPACE" \
  --docker-server="${ACR_NAME}.azurecr.io" \
  --docker-username="$SP_ID" \
  --docker-password="$SP_PASS" \
  --docker-email="unused@example.com"

