# Gateway API foundation

This opt-in role installs the upstream standard Gateway API CRDs (v1.7.0)
and Traefik Proxy v3.8.3 (Helm chart 43.4.0) from checksum-pinned artifacts.
It creates one GatewayClass, one private Gateway, and a ClusterIP service.
The default Traefik admin dashboard, legacy Ingress providers, NodePort,
LoadBalancer, host ports, and public routes are disabled.

The Gateway can only accept routes in its own namespace at this stage.
The private dashboard, HTTPS, workstation access control and LAN DNS
will be introduced separately. Existing public services and Nginx routes
are not modified.

## Apply

Use the existing entry point on an administrative Ansible session:
```bash
ansible-playbook -i ansible/inventory/kubernetes.yml ansible/playbooks/site.yml --limit master --tags gateway-api --check
ansible-playbook -i ansible/inventory/kubernetes.yml ansible/playbooks/site.yml --limit master --tags gateway-api
```

The role is restricted to the control plane and runs only when explicitly
selected. It uses the control plane's existing admin kubeconfig; no
CircleCI deployment credential is elevated. Check mode makes no changes.
The pinned Helm binary and chart are downloaded temporarily, not installed
system-wide. Helm rolls back on a failed release upgrade; CRDs are retained
even if the release fails.

## Verify

```bash
kubectl get gatewayclass
kubectl -n gateway-system get gateway,svc,deploy
kubectl get ingress -A
```

The controller and Gateway should be accepted and the service must remain
ClusterIP. No application routes are created in this foundation step.

## Upstream

- https://doc.traefik.io/traefik/reference/install-configuration/providers/kubernetes/kubernetes-gateway/
- https://github.com/traefik/traefik-helm-chart/releases/tag/v43.4.0
- https://gateway-api.sigs.k8s.io/
