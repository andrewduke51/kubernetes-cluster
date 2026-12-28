# Private Gateway API

Traefik is deployed directly by Helm from the existing CircleCI runner; no Ansible role or new CI context. This isolated gateway is ClusterIP-only and does not alter existing ingress, NodePorts, or public traffic.

One-time Kubernetes administrator bootstrap (run from the repository root):

```bash
crds=$(mktemp)
curl -fsSL https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.7.0/standard-install.yaml -o "$crds"
printf '%s  %s\n' 4e2602c4cbe1afbc394d86f4ac6522e1a5263b01133bba1e40a6d1a549e753a1 "$crds" | sha256sum -c - && \
  kubectl apply --server-side -f "$crds"
rm -f "$crds"
kubectl wait --for=condition=Established --timeout=120s \
  crd/gatewayclasses.gateway.networking.k8s.io \
  crd/gateways.gateway.networking.k8s.io \
  crd/httproutes.gateway.networking.k8s.io
kubectl apply -f platform/gateway/bootstrap.yaml
```

Once bootstrapped, trigger the existing `kubernetes-build` workflow on `main` with the boolean pipeline parameter `deploy_gateway: true`. It runs `ops/deploy-gateway.sh`, verifies the release and checks the Gateway is accepted and programmed. Normal runs do not redeploy the infrastructure controller. Use the existing restricted `KUBERNETES_KUBECONFIG_B64`; there is no administrator kubeconfig in CI. The controller can read secrets only in `gateway-system`, not in application or Vault namespaces. The dedicated namespace enforces restricted pod security. Future CRD/RBAC upgrades require an administrator review and apply before Helm upgrades.

Routes and HTTPS access for the private dashboard are a separate change; the gateway is not externally reachable yet.
