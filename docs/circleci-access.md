# CircleCI Kubernetes access

Routine Kubernetes CI uses a dedicated client certificate with the username
`circleci-deployer` (no privileged group), not a cluster-admin kubeconfig.
The intended permissions are defined in [RBAC](../platform/ci/rbac.yaml):
- Read node health, the Weave Net DaemonSet, and CoreDNS Deployment.
- Update the existing Flask Deployment and Service in `app`.
- Update the existing Nelson StatefulSet and Service in `mongo`.
- Read and exec into app pods for the existing MongoDB connectivity check.

No direct Secret, RBAC, Vault, node mutation, namespace, PV or network-policy
permissions. Workload update permissions are powerful: a deployer can change
pod templates, so namespace workload permissions are not an isolation boundary
against a malicious pipeline. Treat runner SSH access separately; this change
restricts Kubernetes API credentials, not all runner privileges.

An operator bootstraps RBAC and cluster-scoped Nelson resources:

```sh
kubectl apply -f platform/ci/rbac.yaml
kubectl apply -f deployments/nelson-bootstrap.yaml
```

The runtime pipeline only applies `deployments/database.yaml`. The current
Flask publish workflow checks the existing deployment; Helm release upgrades
remain operator-managed (existing Helm release records use Secret storage).

Issue a short-lived dedicated client certificate using the Kubernetes client
CSR signer, with CN=circleci-deployer and no organization/group. Use the
cluster CA and existing trusted private API endpoint to construct a separate
kubeconfig. Do not copy the administrator's user stanza. Keep the private key
and base64 kubeconfig out of Git, logs and command output. Verify allowed and
denied actions with the new kubeconfig before replacing the masked project
variable `KUBERNETES_KUBECONFIG_B64`. Leave the shared deployment context and
other projects unchanged. Rotate the certificate before its expiry. The private AWS Secrets Manager entry holds the dedicated kubeconfig; Terraform manages its metadata only, never the secret value.

Migration: the RBAC and dedicated credential were verified on December 27, 2026. Merge this change first, then replace the
project variable and verify a normal main pipeline. Until that verification,
the previous configuration remains in place; do not claim migration complete.
