#!/usr/bin/env bash
set -euo pipefail

: "${KUBERNETES_KUBECONFIG_B64:?Set the Kubernetes kubeconfig in CircleCI}"

umask 077
kubeconfig=$(mktemp)
trap 'rm -f -- "$kubeconfig"' EXIT
printf '%s' "$KUBERNETES_KUBECONFIG_B64" | base64 -d > "$kubeconfig"
unset KUBERNETES_KUBECONFIG_B64
kubectl=(kubectl --kubeconfig "$kubeconfig")

"${kubectl[@]}" apply -f deployments/database.yaml
"${kubectl[@]}" -n mongo rollout status statefulset/mongo-statefulset --timeout=180s
"${kubectl[@]}" -n app exec deploy/app-deployment -- python -c '
from pymongo import MongoClient

with MongoClient("mongodb://mongo-service.mongo:27017/", serverSelectionTimeoutMS=8000) as client:
    client.admin.command("ping")
print("Nelson can reach MongoDB.")
'
