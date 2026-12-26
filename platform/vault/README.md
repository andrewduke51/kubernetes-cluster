# BetweenUs Vault Community

One Raft member with a retained local PV. There is no failover. The 4 GiB claim is a scheduling allocation on the worker filesystem, not a quota. Monitor disk space and maintain encrypted off-node Raft snapshots after initialization. Never initialize a replacement if existing data is missing.

## Fresh installation

Use an authorized Helm and kubectl workstation. Check the context, existing releases, volumes and namespace first. Choose a worker with persistent disk and set WORKER to its Kubernetes hostname label. On that worker only, create an unused directory with sudo install -d -m 0700 -o 100 -g 1000 /var/lib/vault-raft. From this directory run:

```bash
sed "s/WORKER_HOSTNAME/${WORKER:?}/" base.yaml | kubectl apply -f -
bash issue-tls.sh
helm pull vault --repo https://helm.releases.hashicorp.com --version 0.35.0
echo 'af113ee85a97e425dabd2c6a92f04cd46716a370c0dc4e66034d456647ada1de  vault-0.35.0.tgz' | sha256sum -c -
helm install vault ./vault-0.35.0.tgz -n vault -f values.yaml
kubectl -n vault exec vault-0 -- vault status
```

## Operator handoff

Expect status exit 2 while sealed. Only on a confirmed fresh instance with Initialized false, use a private unrecorded terminal with secure storage ready. Run once:

```bash
kubectl -n vault exec -it vault-0 -- vault operator init -key-shares=5 -key-threshold=3
```

Save each share separately offline under independent custody. Protect the initial root token separately. Never paste these into commands, tickets or logs. Run the following unseal command three times with different shares at the hidden prompt, including after restarts. Never repeat init.

```bash
kubectl -n vault exec -it vault-0 -- vault operator unseal
kubectl -n vault exec vault-0 -- vault status
kubectl -n vault wait --for=condition=Ready pod/vault-0 --timeout=90s
```

Configure audit logging, scoped operator and workload authentication and backups before use. Revoke the bootstrap token after verifying replacement admin access. Never give the app root credentials.

Only Vault and pods labeled app.kubernetes.io/name=betweenus in the betweenus namespace are allowed API ingress. Clients must trust ca.crt from the vault-ca ConfigMap at https://vault.vault.svc.cluster.local:8200. Distribute only the public CA. The installation script destroys the ephemeral CA signing key. Rotate the one-year certificate before expiry with a new CA, overlapping client trust and a controlled server restart with unseal custodians available. Do not rerun the fresh install over an existing release.
