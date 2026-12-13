#!/usr/bin/env bash
set -euo pipefail

: "${KUBERNETES_PING_INVENTORY:?Set the private inventory in CircleCI}"
: "${KUBERNETES_PING_SSH_KEY:?Set the dedicated SSH private key in CircleCI}"

umask 077
ping_dir="$(mktemp -d)"

cleanup() {
  rm -f -- "$ping_dir/inventory.yml" "$ping_dir/identity" "$ping_dir/ansible.log"
  rmdir -- "$ping_dir"
}
trap cleanup EXIT

printf '%s' "$KUBERNETES_PING_INVENTORY" | base64 -d > "$ping_dir/inventory.yml"
printf '%s' "$KUBERNETES_PING_SSH_KEY" | base64 -d > "$ping_dir/identity"

ssh_args=(
  -o BatchMode=yes
  -o PreferredAuthentications=publickey
  -o IdentitiesOnly=yes
  -o ForwardAgent=no
  -o StrictHostKeyChecking=no
  -o UpdateHostKeys=no
  -o UserKnownHostsFile=/dev/null
  -o GlobalKnownHostsFile=/dev/null
)

ping_status=0
.venv/bin/ansible-playbook -i "$ping_dir/inventory.yml" \
  --private-key "$ping_dir/identity" --ssh-common-args "${ssh_args[*]}" \
  ansible/playbooks/ping.yml > "$ping_dir/ansible.log" 2>&1 || ping_status=$?

# Publish only the anonymous recap. Raw SSH errors can contain private addresses.
awk '
  /^[[:alnum:]_.-]+[[:space:]]+: ok=[0-9]+/ {
    sub(/^[^:]+: /, "")
    printf "VM %d: %s\n", ++count, $0
  }
  END { if (!count) { print "No VM results were reported."; exit 1 } }
' "$ping_dir/ansible.log"

exit "$ping_status"
