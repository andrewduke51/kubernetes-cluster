# UNEAT 2.0 project instructions

- Act as the implementation engineer; ChatGPT provides architecture and planning guidance. Inspect the repository and relevant existing configurations before changing them. Preserve existing work unless a change is explicitly authorized.
- Follow the roadmap in `docs/progress.md`, beginning with Proxmox updates and hardware health checks. Do not skip this phase.
- Keep `docs/architecture.md`, `docs/progress.md`, `docs/decisions.md`, and `docs/proxmox-health.md` concise and synchronized with the actual infrastructure. After each completed task, record verified results, unresolved issues, and next steps as applicable. Distinguish reported information, plans, and verified observations.
- This repository is a public professional DevOps and Platform Engineering portfolio. Produce production-quality code, clear documentation, reusable modules, meaningful commit messages, and architecture diagrams where useful. Avoid unnecessary complexity and apply practical industry best practices.
- Never expose or commit credentials, tokens, private keys, public-facing infrastructure details, or sensitive system information. Use sanitized examples and environment variables where appropriate; never place real secrets in examples. Review changes and command output for sensitive data before publication or committing. Store necessary sensitive operational details outside this public repository.
- Obtain user approval before destructive operations, network changes, reboots, and Git pushes. Explain the intended action and impact before requesting approval. Do not infer approval from elapsed time.
- Treat existing ESXi-era code and automation as legacy until reviewed and verified for the new environment. Do not run deployment automation blindly.
- Run the shared Ansible `ping_role` role first in every play that configures VMs, including future VM playbooks. Run the connectivity check without privilege escalation.
- Use the Git-ignored `local_files/kubernetes-ping.yml` as the source of truth for Kubernetes Ansible inventory. After each edit, validate that file and refresh the CircleCI project variable `KUBERNETES_PING_INVENTORY` from its exact base64-encoded contents.
- Validate new Kubernetes playbook stages from the workstation with the private inventory before handing them to the CircleCI runner.
- Prefer small, reviewable changes and verify their results. Record failures and uncertainty instead of assuming success.
