# Architecture decisions

## UNEAT 2.0 direction

- **Reported decision:** Rebuild the home lab on Proxmox instead of ESXi. Existing ESXi-era repository content is retained for review and possible reuse.
- **DNS inventory.** Use the lab's `home.arpa` names directly in the Kubernetes inventory. The workstation and runner resolve them through system DNS.
- **Infrastructure ownership.** The private infrastructure project owns Proxmox, VM provisioning, DNS, and the host baseline. This repository owns Kubernetes, its Ansible inventory, and GitOps setup.
- **Rebuild direction.** Retain kubeadm, containerd, the single-control-plane topology with two workers, and the existing repository layout where compatible with Ubuntu 24.04.
- **VM connectivity.** Run the shared Ansible `ping_role` role first in every play that configures VMs, including future VM playbooks. Run the connectivity check without privilege escalation.
- **Fresh installation.** Give bootstrap a dedicated Ansible entry point so upgrade and etcd repair roles run only during explicit maintenance.
- **Application sequence.** Refresh the existing UNEAT engineering site with Flask and Jinja and preserve its article URLs and demo routes. Use the existing CircleCI and Helm workflow. BetweenUs is the next separate application. Argo CD is deferred.
- **Site addresses.** Use `uneat.space/aboutme` for Andrew’s bio, `uneat.space/portfolio` for the engineering portfolio, and `uneat.space/storage` for the storage build log; the home page remains the field notes. The older build-log paths remain accessible. BetweenUs keeps its separate origin. Nginx sends public web traffic to the shared Gateway, which routes it to Flask.
