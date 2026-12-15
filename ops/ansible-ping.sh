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
UNEAT_VAGRANT_PUBLIC_KEY="$(ssh-keygen -y -P '' -f "$ping_dir/identity")"
export UNEAT_VAGRANT_PUBLIC_KEY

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

playbook="${1:-ansible/playbooks/test-connection.yml}"
if (( $# > 0 )); then shift; fi
printf 'Ansible playbook: %s\n' "${playbook##*/}"
ping_status=0
ansible-playbook -i "$ping_dir/inventory.yml" \
  --private-key "$ping_dir/identity" --ssh-common-args "${ssh_args[*]}" \
  "$playbook" "$@" > "$ping_dir/ansible.log" 2>&1 || ping_status=$?

# Publish only the anonymous recap. Raw SSH errors can contain private addresses.
awk -v color="${ANSIBLE_FORCE_COLOR:-0}" '
  { gsub(/\033\[[0-9;]*m/, "") }
  /^[[:alnum:]_.-]+[[:space:]]+: ok=[0-9]+/ {
    sub(/^[^:]+: /, "")
    if (color == "1") {
      code = / (unreachable|failed)=[1-9]/ ? 31 : 32
      printf "\033[%smVM %d: %s\033[0m\n", code, ++count, $0
    } else {
      printf "VM %d: %s\n", ++count, $0
    }
  }
  END { if (!count) { print "No VM results were reported."; exit 1 } }
' "$ping_dir/ansible.log"

exit "$ping_status"
