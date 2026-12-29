#!/usr/bin/env bash
set -euo pipefail
: "${KUBERNETES_KUBECONFIG_B64:?Set the Kubernetes kubeconfig in CircleCI}"

umask 077
kubeconfig=$(mktemp)
trap 'rm -f -- "$kubeconfig"' EXIT
printf '%s' "$KUBERNETES_KUBECONFIG_B64" | base64 -d > "$kubeconfig"
unset KUBERNETES_KUBECONFIG_B64
kubectl=(kubectl --kubeconfig "$kubeconfig" --namespace app)

# The restricted deployer can update the existing Deployment but cannot read
# Helm release secrets. Render the chart, then reconcile just the Deployment.
helm template app HELM --namespace app -f HELM/app-values.yaml \
    --show-only templates/app-deployment.yaml | "${kubectl[@]}" apply -f -
if [[ "${1:-}" == --refresh ]]; then
    "${kubectl[@]}" rollout restart deployment/app-deployment
fi
"${kubectl[@]}" rollout status deployment/app-deployment --timeout=180s
"${kubectl[@]}" get deployment app-deployment -o custom-columns=NAME:.metadata.name,IMAGE:.spec.template.spec.containers[0].image,READY:.status.readyReplicas
