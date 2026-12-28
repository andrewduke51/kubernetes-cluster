#!/usr/bin/env bash
set -euo pipefail
set +x
umask 077
: "${KUBERNETES_KUBECONFIG_B64:?Set the deployment kubeconfig in CircleCI}"
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
printf '%s' "$KUBERNETES_KUBECONFIG_B64" | base64 -d > "$work/config"
unset KUBERNETES_KUBECONFIG_B64
export KUBECONFIG="$work/config"
chart="$work/traefik.tgz"
curl -fsSL https://traefik.github.io/charts/traefik/traefik-43.4.0.tgz -o "$chart"
printf '%s  %s\n' 5a76c662e184b27149eb920fdefe45a1cc32f8bd564fbaa5b861f5112daa9233 "$chart" | sha256sum -c -
helm upgrade --install uneat-gateway "$chart" \
  --namespace gateway-system --skip-crds --rollback-on-failure --timeout 180s \
  --values platform/gateway/values.yaml
kubectl -n gateway-system rollout status deployment/uneat-gateway --timeout=180s
kubectl -n gateway-system wait --for=condition=Accepted --timeout=120s gateway/uneat-private
kubectl -n gateway-system wait --for=condition=Programmed --timeout=120s gateway/uneat-private
test "$(kubectl -n gateway-system get svc uneat-gateway -o jsonpath='{.spec.type}')" = ClusterIP
