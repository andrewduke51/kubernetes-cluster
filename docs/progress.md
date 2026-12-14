# UNEAT 2.0 progress

## Current status

- The private infrastructure project recorded a Proxmox health inspection, cached update check, successful template restore, and provisioning of three Ubuntu 24.04 VMs. See [Proxmox health](proxmox-health.md) for the scope of the checks.
- The Kubernetes handoff is pending. Confirm trusted SSH access, the intended node roles, and completion of the private Ansible OS baseline.
- The `ping_role` role passed syntax and local checks. On 2026-12-13, all three VMs returned `pong` with zero changes using Git-ignored inventory derived from Terraform. One passed strict SSH verification. The other two passed a one-time SSH check with host-key verification disabled. The daily ping job uses the same host-key bypass for its isolated connectivity check.
- `site.yml` now targets `kubernetescluster` and declares one Kubernetes version. Its default run checks prerequisites. The `ping` and `prerequisites` tags select read-only checks. The explicit `prepare` tag configures containerd and installs the pinned kubeadm packages. The workstation prerequisite run and prepare check-mode preview passed. After the live workstation run, all three VMs reported containerd 2.2.1 active with CRI ready, systemd cgroups and IPv4 forwarding enabled, and kubeadm, kubelet, and kubectl pinned and held at 1.36.3. No node had been initialized. Cluster initialization, upgrades, and etcd repair remain separate from this entry point.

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
- All three Ubuntu 24.04 VMs have cgroup v2, swap disabled, and a pending reboot. The private Kubernetes API DNS record and its live Pi-hole response differ from the control-plane address. Review the bundled Weave Net manifest before choosing the cluster network plugin.
- Validate the fresh-install playbook locally. After an approved bootstrap, verify node readiness, CoreDNS, and pod networking before moving to GitOps.
- Review tracked content for sensitive information before publication.

## Kubernetes build

The CircleCI configuration validates locally. The Kubernetes build workflow runs on pushes to `main` and on its daily schedule. Its first milestone runs `test-connection.yml`, which starts with `ping_role`, checks non-interactive sudo, and configures the `vagrant` account, account-specific sudo, and authorized keys. The job keeps the public key derived from its CI identity and adds the repository's `vagrant.pub`. The private inventory can supply additional `vagrant_authorized_keys`. Shutdown requires the explicit `shutdown` tag. The job uses Ansible and its collections provisioned on the Pi runner by the private infrastructure playbook. The Git-ignored `local_files/kubernetes-ping.yml` is the source of truth for Ansible inventory. Refresh the base64-encoded `KUBERNETES_PING_INVENTORY` project variable whenever that file changes. The current three-host file was uploaded and the project variable was confirmed. The runner also reads `KUBERNETES_PING_SSH_KEY` from the project environment. Fork builds and sharing secrets with forks are disabled in this project. It uses the existing infrastructure CI identity with public-key authentication, skips server host-key verification, and discards encountered host keys.

The daily CircleCI workflow uses `30 0 * * *` UTC on `main`, or 7:30 p.m. fixed EST year-round. The job calls `ops/ansible-ping.sh` for a colored, anonymized per-node recap. Pipeline 647 passed, and read-only SSH verified that all three VMs now have both the Terraform-provisioned key and the repository's `vagrant.pub` in `authorized_keys`. The first scheduled run of the updated workflow still needs verification.
