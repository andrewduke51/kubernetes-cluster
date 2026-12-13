# UNEAT 2.0 progress

## Current status

- The private infrastructure project recorded a Proxmox health inspection, cached update check, successful template restore, and provisioning of three Ubuntu 24.04 VMs. See [Proxmox health](proxmox-health.md) for the scope of the checks.
- The Kubernetes handoff is pending. Confirm trusted SSH access, the intended node roles, and completion of the private Ansible OS baseline.
- The `ping` role passed syntax and local checks. On 2026-12-13, all three VMs returned `pong` with zero changes using Git-ignored inventory derived from Terraform. One passed strict SSH verification. The other two passed a one-time SSH check with host-key verification disabled. The daily ping job uses the same host-key bypass for its isolated connectivity check.
- The legacy Kubernetes playbook combines fresh bootstrap, upgrade diagnostics, etcd endpoint repair, and upgrades. The first implementation task is a dedicated fresh-install path using the existing Ansible role layout.

## Roadmap and pending work

1. Proxmox updates and hardware health checks.
2. External backup storage.
3. Raspberry Pi and Pi-hole.
4. CircleCI self-hosted runner.
5. Terraform VM provisioning.
6. Ansible configuration.
7. Kubernetes deployment.
8. Argo CD and GitOps.
9. UNEAT blog redesign focused on Harley-Davidson and motorcycles.

## Next steps and unresolved issues

- Check VM reachability with SSH host-key verification, Ansible access, and resolution of the planned API endpoint. Confirm OS baseline status in the private project.
- Review the containerd configuration and Kubernetes package pins for Ubuntu 24.04. Review the bundled Weave Net manifest before choosing the cluster network plugin.
- Validate the fresh-install playbook locally. After an approved bootstrap, verify node readiness, CoreDNS, and pod networking before moving to GitOps.
- Review tracked content for sensitive information before publication.

## Kubernetes build

The CircleCI configuration validates locally. The Kubernetes build workflow runs on pushes to `main` and on its daily schedule. Its first milestone is to verify all VM connections with Ansible ping. The job reads base64-encoded `KUBERNETES_PING_INVENTORY` (YAML) and `KUBERNETES_PING_SSH_KEY` from the CircleCI project environment. Fork builds and sharing secrets with forks are disabled in this project. It uses the existing infrastructure CI identity with public-key authentication, skips server host-key verification, and discards encountered host keys.

The daily CircleCI workflow uses `30 0 * * *` UTC on `main`, or 7:30 p.m. fixed EST year-round. The job calls `ops/ansible-ping.sh`, which reports per-node results without printing inventory addresses or raw SSH errors. Pipeline 644 passed Ansible ping on all three VMs with zero changes, unreachable hosts, or failures using the project variables. The old context was removed after that run. The extracted operations script also passed against all three VMs with zero changes. The first scheduled run still needs verification.
