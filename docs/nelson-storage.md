# Nelson MongoDB local storage

Worker 02 mounts its dedicated 10 GiB ext4 Nelson disk by UUID at `/mnt/data/data-nelson`. MongoDB uses the `mongo/` subdirectory through the retained `mongo0-pv` and `mongo-pvc-mongo-statefulset-0` binding. Vault uses a different disk and is not part of this mount.

The December 27, 2026 migration moved the mount, not the data: MongoDB was scaled to zero, a cold archive was created on the worker OS disk and verified against the data, the same filesystem was remounted, and the retained PV/PVC binding was recreated with the new local path. The old path is no longer mounted. The original fstab and cold archive/checksum are retained in `/var/backups/nelson-mongo-20261227/`. This is a local migration backup, not an offsite backup.

For future mount changes, stop MongoDB first, verify the disk identity and an independent cold backup, preserve the Retain policy, and recreate only the affected static binding if its immutable local path changes. Never format the data disk, force-delete protected resources, or permit MongoDB to start on the unmounted root directory. Verify the mounted UUID, PV/PVC Bound state, and MongoDB readiness before declaring the change complete.

The dedicated storage playbook refuses to switch an active legacy mount and verifies the mounted UUID before creating the data directory.

The namespace, retained PV, and network policy are managed by an administrator using `deployments/nelson-bootstrap.yaml`. Routine CI applies only the existing namespaced Service and StatefulSet in `deployments/database.yaml`.
