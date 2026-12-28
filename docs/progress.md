# UNEAT 2.0 progress

## Current status

- The private infrastructure project recorded a Proxmox health inspection, cached update check, successful template restore, and provisioning of three Ubuntu 24.04 VMs. See [Proxmox health](proxmox-health.md) for the scope of the checks.
- The Kubernetes handoff is complete. The three Ubuntu VMs are assigned to one control plane and two workers.
- The `ping_role` role passed syntax and local checks. On 2026-12-13, all three VMs returned `pong` with zero changes using Git-ignored inventory derived from Terraform. One passed strict SSH verification. The other two passed a one-time SSH check with host-key verification disabled. The daily ping job uses the same host-key bypass for its isolated connectivity check.
- `site.yml` selects roles by inventory group and declares one Kubernetes version. Its default Kubernetes run checks prerequisites. The `ping` and `prerequisites` tags select read-only checks. The explicit `prepare` tag configures containerd and installs the pinned kubeadm packages. The workstation prerequisite run and prepare check-mode preview passed. After the live workstation run, all three VMs reported containerd 2.2.1 active with CRI ready, systemd cgroups and IPv4 forwarding enabled, and kubeadm, kubelet, and kubectl pinned and held at 1.36.3. No node had been initialized. The opt-in `bootstrap`, `cni`, and `join` stages were applied from WSL. Kubernetes 1.36.3 is running on one control plane and two workers. All three nodes, the three Weave Net 2.8.1 pods, and both CoreDNS replicas were verified ready from the workstation. Upgrades and etcd repair remain separate.

## Roadmap and pending work

1. Proxmox updates and hardware health checks.
2. External backup storage.
3. Raspberry Pi and Pi-hole.
4. CircleCI self-hosted runner.
5. Terraform VM provisioning.
6. Ansible configuration.
7. Kubernetes deployment.
8. Refresh the engineering site and preview it alongside the storage build log through CircleCI and Helm.
9. Build BetweenUs as a separate application.
10. Revisit Argo CD after the application work.

## Next steps and unresolved issues

- Check VM reachability with SSH host-key verification, Ansible access, and resolution of the planned API endpoint. Confirm OS baseline status in the private project.
- Post-reboot checks on all three VMs showed cleared reboot flags, active containerd with CRI ready, and IPv4 forwarding still enabled. Pi-hole and every VM resolver return the control-plane address for the Kubernetes API name. The private inventory now has `master` and `workers` under `kubernetescluster`. CircleCI received the updated inventory, and a workstation ping passed on all three VMs. The workstation has kubectl 1.36.3 in `~/.local/bin`, and the owner’s local kubeconfig passed the API health checks. The opt-in `reconcile_cluster` CircleCI parameter runs the `bootstrap,cni,join` stages. Push and daily runs check node access, host prerequisites, and Kubernetes health. The health check and application jobs use the masked `KUBERNETES_KUBECONFIG_B64` project variable. The dedicated deployment-only certificate and RBAC migration is documented in [CircleCI access](circleci-access.md).
- Complete the CircleCI credential migration after the scoped deployment workflow is merged and verified; keep administrator credentials off the pipeline.
- Review tracked content for sensitive information before publication.

## Kubernetes build

The Kubernetes build workflow runs on pushes to `main` and on its daily schedule. It starts with `test-connection.yml`, which runs `ping_role`, checks non-interactive sudo, and configures the `vagrant` account and its authorized keys. Shutdown requires the explicit `shutdown` tag. The Pi runner provides Ansible and its collections. The Kubernetes and Nginx steps use [the tracked DNS inventory](../ansible/inventory/kubernetes.yml) with fully qualified `home.arpa` names. Site playbook runs select the intended host group with `--limit`. The runner reads its SSH identity from `KUBERNETES_PING_SSH_KEY`. Kubernetes SSH still skips host-key verification in CI. Fork builds and sharing secrets with forks are disabled.

Earlier on 2026-12-24, WSL resolved all three node names and the API name to the expected addresses, and all four answered ICMP. Ansible ping through the tracked inventory passed on all three nodes with zero changes. Direct queries to Pi-hole returned the expected records, but the Pi's system resolver failed to resolve them with public DNS first. The revised inventory resolved all three node names and the API name from WSL. The workstation Ansible ping passed on all three nodes with zero changes using the CI host-key behavior. Strict SSH verification still needs trusted hostname entries. Pi-hole answered the four Kubernetes lookups while the Pi system resolver initially answered none. The Pi now uses Pi-hole first, and the CircleCI runner account resolved all five Kubernetes and Nginx names plus public test names. The Nginx DNS host key was pinned and verified with strict SSH. CircleCI pipeline 669 passed the Kubernetes and Nginx deployment using the shared inventory. `KUBERNETES_PING_INVENTORY` and `NGINX_INVENTORY` were removed from the project after that run.

The daily CircleCI workflow uses `30 0 * * *` UTC on `main`, or 7:30 p.m. fixed EST year-round. The job calls `ops/ansible-ping.sh` for a colored, anonymized per-node recap. Pipeline 647 passed, and read-only SSH verified that all three VMs now have both the Terraform-provisioned key and the repository's `vagrant.pub` in `authorized_keys`. Pipeline 649 verified the Pi runner’s installed Ansible by running `test-connection.yml` and the read-only `site.yml` prerequisite checks on all three VMs. Both plays reported zero changes, unreachable hosts, or failures. The first scheduled run of this revision still needs verification.

Pipeline 652 identified a DNS resolution failure on the Pi runner. The project kubeconfig now connects to the private control-plane address from inventory and validates the TLS certificate against the API's DNS name. Pipeline 653 ran the opt-in Ansible reconcile with zero changes, unreachable hosts, or failures across all three VMs. Pipeline 654 passed with the default settings used by the daily schedule. Both runs verified three Ready nodes, three Ready Weave Net pods, and two available CoreDNS replicas.

## Demo website

Helm release `app` is deployed in namespace `app` with two Ready replicas. Revision 2 restored NodePort 31653. The original homepage, stylesheet and both blog pages returned HTTP 200 through the worker's NodePort. Nginx provides HTTPS. The Project Nelson deployment provides MongoDB for the application.

The local site refresh gives the homepage and both ZooKeeper articles a shared Flask and Jinja layout. The original article URLs, static assets, and demo routes passed local checks. Headless Chrome verified the three editorial pages at phone, tablet, and desktop widths. The next release step is a preview through the existing CircleCI and Helm workflow.

The storage build log has a dated first entry on the 2020 move that inspired UNEAT Storage. Local requests with `demo.uneat.space` show the build log, while `aboutme.uneat.space` shows the engineering site. Both hostnames and the existing article paths passed local HTTP checks. The new hostname and site changes are pending deployment.

The legacy visitor counter route and its template were removed from the application. Project Nelson’s admin routes, MongoDB deployment, and persistent storage remain in service. BetweenUs is planned as a separate application at `betweenus.uneat.space`.

## Project Nelson

The dedicated 10 GiB virtual disk from external Proxmox storage is mounted by UUID on worker 02. The MongoDB claim binds to a retained local volume on that disk. Private CircleCI pipeline 27 applied the host CPU model. The worker returned Ready with AVX, the disk remounted, and MongoDB started. The Kubernetes CircleCI workflow mounts the volume and applies the MongoDB manifests.
