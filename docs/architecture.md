# UNEAT 2.0 architecture

## Current infrastructure

The private infrastructure project records Proxmox with external backup storage, three provisioned Ubuntu 24.04 VMs, and Pi-hole and a self-hosted CircleCI runner on a Raspberry Pi. That project owns Terraform, internal DNS, and the Ansible OS baseline. The Kubernetes handoff is complete. The tracked Kubernetes inventory uses fully qualified names under `home.arpa`, resolved through the workstation or runner's system DNS.

## Target direction

The cluster runs Kubernetes 1.36.3 on Ubuntu 24.04 with kubeadm, containerd, one control-plane node, and two workers. The API uses private DNS. Weave Net 2.8.1 and CoreDNS passed readiness checks on the rebuilt cluster. Ansible stages run from WSL during initial validation. CircleCI runs cluster automation, and Helm manages the demo release. Argo CD remains planned.

The original Flask demo runs as two replicas installed with Helm. Its Kubernetes Service exposes HTTP on NodePort 31653. The private infrastructure repository provisions the proxy VM and its DNS record. The tracked inventory includes the proxy and points Nginx at the two worker DNS names.
