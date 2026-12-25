#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

umask 077
ping_dir="$(mktemp -d)"

cleanup() {
  rm -f -- "$ping_dir/inventory.yml" "$ping_dir/identity" "$ping_dir/known_hosts" "$ping_dir/ansible.log"
  rmdir -- "$ping_dir"
}
trap cleanup EXIT

inventory_path="$repo_dir/ansible/inventory/kubernetes.yml"
if [[ -n "${ANSIBLE_INVENTORY_VAR:-}" ]]; then
  inventory_var="$ANSIBLE_INVENTORY_VAR"
  inventory="${!inventory_var:?Set the private Ansible inventory in CircleCI}"
  inventory_path="$ping_dir/inventory.yml"
  printf '%s' "$inventory" | base64 -d > "$inventory_path"
else
  : "${KUBERNETES_DNS_DOMAIN:?Set the private DNS suffix for the Kubernetes nodes}"
fi

ssh_args=(
  -o BatchMode=yes
  -o PreferredAuthentications=publickey
  -o IdentitiesOnly=yes
  -o ForwardAgent=no
  -o UpdateHostKeys=no
  -o GlobalKnownHostsFile=/dev/null
)

if [[ -n "${UNEAT_SSH_PUBLIC_KEY:-}" ]]; then
  : "${NGINX_KNOWN_HOSTS:?Set the trusted Nginx SSH host key in CircleCI}"
  printf '%s' "$NGINX_KNOWN_HOSTS" | base64 -d > "$ping_dir/known_hosts"
  identity="$UNEAT_SSH_PUBLIC_KEY"
  UNEAT_VAGRANT_PUBLIC_KEY="$(cat "$identity")"
  ssh_args+=(-F /dev/null -o StrictHostKeyChecking=yes -o "UserKnownHostsFile=$ping_dir/known_hosts")
else
  : "${KUBERNETES_PING_SSH_KEY:?Set the dedicated SSH private key in CircleCI}"
  identity="$ping_dir/identity"
  printf '%s' "$KUBERNETES_PING_SSH_KEY" | base64 -d > "$identity"
  UNEAT_VAGRANT_PUBLIC_KEY="$(ssh-keygen -y -P '' -f "$identity")"
  ssh_args+=(-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null)
fi
export UNEAT_VAGRANT_PUBLIC_KEY

playbook="${1:-ansible/playbooks/test-connection.yml}"
if (( $# > 0 )); then shift; fi
printf 'Ansible playbook: %s\n' "${playbook##*/}"
ping_status=0
ansible-playbook -i "$inventory_path" \
  --private-key "$identity" --ssh-common-args "${ssh_args[*]}" \
  "$playbook" "$@" > "$ping_dir/ansible.log" 2>&1 || ping_status=$?

# Publish only the anonymous recap. Raw SSH errors can contain private addresses.
awk -v color="${ANSIBLE_FORCE_COLOR:-0}" '
  { gsub(/\033\[[0-9;]*m/, "") }
  /^TASK \[/ { sub(/ \*+$/, ""); task=$0 }
  /^fatal:/ { if (task) print task }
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
