# Proxmox health and system information

## Recorded checks

The private infrastructure project recorded these results on 2026-12-13.

- The internal SSD passed SMART. Host memory, temperatures, storage capacity, and system logs were checked. Cached APT metadata showed zero available upgrades.
- The external SSD is active as ISO and backup storage. Its USB enclosure exposed some SMART attributes, with full SMART status unavailable. Host logs included a USB warning.
- A template backup passed its integrity check and restored successfully as a stopped template. Terraform subsequently verified the three provisioned VMs with a no-change plan.
- On 2026-12-24, a read-only Windows 11 VM preflight found enough available memory and thin storage for 4 vCPUs, 8 GiB RAM, and an 80 GiB disk. The host CPU is outside Microsoft's supported processor list for Windows 11. All Kubernetes nodes were Ready and both application replicas were available. No VM changes were applied.
- The owner reported that upgrading the workstation to Windows Server 2025 resolved the blocker and removed the need for a Windows 11 VM.

## Unresolved issues and next steps

- A fresh package metadata check, external storage stability, and reboot persistence remain open. Scheduled backups and booting a restored guest still need verification.
- Verify guest SSH access and the OS baseline before Kubernetes bootstrap.
