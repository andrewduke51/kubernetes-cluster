# UNEAT 2.0 architecture

## Current infrastructure

The private infrastructure project records Proxmox with external backup storage, three provisioned Ubuntu 24.04 VMs, and Pi-hole and a self-hosted CircleCI runner on a Raspberry Pi. That project owns Terraform, inventory, internal DNS, and the Ansible OS baseline. Guest access and baseline completion still need confirmation for the Kubernetes handoff.

## Target direction

Preserve the existing kubeadm and containerd architecture with one control-plane node and two workers, using private DNS for the Kubernetes API endpoint. Reuse `ansible/playbooks/roles/` for cluster setup, `deployments/` for manifests, and `HELM/` for the existing chart. Validate the runtime and cluster networking on Ubuntu 24.04 before installing Argo CD. The UNEAT blog redesign follows cluster and GitOps verification.
