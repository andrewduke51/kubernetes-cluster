# BetweenUs Vault Community

One Raft member with a retained local PV on worker 02. There is no failover. Monitor disk space and maintain encrypted off-node Raft snapshots. Never initialize a replacement if existing data is missing.

## Fresh installation

Provision the dedicated 10 GiB disk with serial vault-raft through infrastructure CI. Verify the external datastore and the disk ID before running the play. From the repository root with authorized inventory access:

```bash
ansible-playbook -i ansible/inventory/kubernetes.yml ansible/playbooks/vault-storage.yml
cd platform/vault
kubectl apply -f base.yaml
kubectl apply -f storage.yaml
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

## Moving an initialized single member

The ext4 filesystem mounts by UUID at /mnt/data/vault-raft. Only that filesystem contains the data child used as the local PV. Never create the child on the underlying root disk. If mounting fails the local volume must fail to mount too.

1. Confirm the old PVC and PV retain data on scale and deletion. Record cluster identity privately. Verify the destination device, mount UUID, free space and empty data directory.
2. Apply storage.yaml. Scale the vault StatefulSet to zero and wait for vault-0 to disappear. Keep the old claim bound. Copy the stopped data directory over SSH preserving numeric ownership, permissions and timestamps. Compare deterministic archive hashes before starting Vault.
3. The claim template is immutable. Orphan-delete only the stopped controller and run helm upgrade vault with the pinned chart and values.yaml in namespace vault. Verify the new claim, worker, TLS and initialized sealed state before private unseal. Check cluster identity and Raft indexes after unseal.
4. For immediate rollback before new writes, scale down and wait, orphan-delete the stopped controller again and run helm rollback vault 1 -n vault --wait=false. Confirm worker 01 and data-vault-0 before unsealing. Once writes resume, never roll back to stale data. First recover the latest consistent state. Keep both retained volumes protected.

## Private UI

Use https://vault.uneat.home.arpa:32444/ui/ from the designated workstation.
The Pi DNS role points to worker 02 and defines the workstation record
win-18suke6n4cj.uneat.home.arpa. Keep the workstation DHCP reservation stable.
Both network policy and nginx check its source IP. This listener includes the
Vault API required by the UI. Never publish it, forward it from the WAN, or
trust client-supplied forwarding headers. Use scoped operator identities.

On initial setup, reconcile the private Pi-hole DNS records first. Run
`bash issue-lan.sh` once to issue the certificate. Then, from this directory,
render the manifest (do not commit the output) and apply it:

```bash
set -o pipefail
python3 render-lan.py | kubectl apply -f -
```

The renderer resolves the workstation hostname via local DNS and accepts exactly
one RFC1918 IPv4 address, substituting it into both the Nginx allowlist and
NetworkPolicy CIDR. It exits without output if DNS fails or is ambiguous. Only run
from a trusted LAN resolver. If the reserved IP changes, reconcile DNS, render and
apply again, then run `kubectl -n vault rollout restart deployment/vault-lan`
to reload Nginx. CircleCI does not issue certificates or apply this manifest.
Verify the public vault-lan-ca ConfigMap certificate fingerprint independently
before importing to the workstation user trust store. The issuer key is discarded.
Renew the leaf before 2027-12-27 15:51 UTC with a fresh issuer and replace trust.
The upstream uses the existing vault-ca. Verify a denied LAN client too.

Upgrade the pinned chart with values.yaml. The single OnDelete server requires
a planned pod restart and private unseal. Never initialize an existing cluster.
Remove access with `python3 render-lan.py | kubectl delete -f -`, before retiring the private DNS entry
and client trust, then revert the UI flag during a maintenance window.
