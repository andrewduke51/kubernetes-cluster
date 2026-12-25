# Architecture decisions

## UNEAT 2.0 direction

- **Reported decision:** Rebuild the home lab on Proxmox instead of ESXi. Existing ESXi-era repository content is retained for review and possible reuse.
- **Reported decision:** Use a dedicated internal DNS domain; the actual domain is excluded from public documentation.
- **Infrastructure ownership.** The private infrastructure project owns Proxmox, VM provisioning, DNS, and the host baseline. This repository owns Kubernetes, its Ansible inventory, and GitOps setup.
- **Rebuild direction.** Retain kubeadm, containerd, the single-control-plane topology with two workers, and the existing repository layout where compatible with Ubuntu 24.04.
- **VM connectivity.** Run the shared Ansible `ping_role` role first in every play that configures VMs, including future VM playbooks. Run the connectivity check without privilege escalation.
- **Fresh installation.** Give bootstrap a dedicated Ansible entry point so upgrade and etcd repair roles run only during explicit maintenance.
