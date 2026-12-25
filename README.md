# UNEAT 2.0

UNEAT 2.0 is a home lab rebuild and engineering portfolio focused on infrastructure automation, platform operations, and GitOps. The rebuild runs on Proxmox VE, with an emphasis on clear decisions, maintainable automation, and verifiable progress.

Proxmox, Pi-hole, CircleCI, Kubernetes, and the demo website are running. Follow [project progress](docs/progress.md) for verified results and open work.

## Architecture

```mermaid
flowchart TD
    TF[Terraform provisioning] --> PVE[Proxmox VE host]
    ANS[Ansible configuration] --> VMs[Virtual machines]
    PVE --> VMs
    VMs --> K8S[Kubernetes]
    GIT[Git repository] --> ARGO[Argo CD / GitOps — planned]
    ARGO --> K8S
    PVE --> BACKUP[External backup storage]
    PI[Raspberry Pi] --> DNS[Pi-hole DNS]
    PI --> CI[CircleCI runner]
    K8S --> APP[Demo website and Nelson]
```

See [architecture](docs/architecture.md) and [decisions](docs/decisions.md) for component roles and open choices.

## Engineering roadmap

1. Check Proxmox updates and hardware health.
2. Establish external backup storage.
3. Configure the Raspberry Pi and Pi-hole.
4. Introduce a CircleCI self-hosted runner.
5. Provision virtual machines with Terraform.
6. Configure systems with Ansible.
7. Deploy Kubernetes.
8. Preview the refreshed engineering site and the storage build log through the existing CircleCI and Helm workflow.
9. Build BetweenUs as a separate application.
10. Revisit Argo CD when the existing deployment workflow needs it.

## Repository guide

- [Project instructions](AGENTS.md): working conventions and approval rules.
- [Architecture](docs/architecture.md): reported current environment and target design.
- [Progress](docs/progress.md): completed work, outstanding issues, and next steps.
- [Decisions](docs/decisions.md): project direction and implementation choices.
- [Proxmox health](docs/proxmox-health.md): health checks and update status.
- `ansible/`, `deployments/`, `HELM/`, `flask-app/`, and `.circleci/`: cluster automation, deployment manifests, the Helm chart, application code, and CircleCI workflows.

This repository is public. Configuration examples must use placeholders or environment variables, and documentation must omit secrets and sensitive infrastructure details.
