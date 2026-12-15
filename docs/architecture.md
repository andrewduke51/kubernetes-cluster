# UNEAT 2.0 architecture

## Current infrastructure

The private infrastructure project records Proxmox with external backup storage, three provisioned Ubuntu 24.04 VMs, and Pi-hole and a self-hosted CircleCI runner on a Raspberry Pi. That project owns Terraform, inventory, internal DNS, and the Ansible OS baseline. Guest access and baseline completion still need confirmation for the Kubernetes handoff.

## Target direction

The cluster runs Kubernetes 1.36.3 on Ubuntu 24.04 with kubeadm, containerd, one control-plane node, and two workers. The API uses private DNS. Weave Net 2.8.1 and CoreDNS passed readiness checks on the rebuilt cluster. Ansible stages run from WSL during initial validation. CircleCI and Helm are the planned delivery path, with Argo CD deferred.
