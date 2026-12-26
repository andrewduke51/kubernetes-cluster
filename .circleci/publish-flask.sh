#!/usr/bin/env bash
set -euo pipefail
set +x
umask 077
test "$CIRCLE_PROJECT_USERNAME/$CIRCLE_PROJECT_REPONAME" = andrewduke51/kubernetes-cluster
test "$CIRCLE_BRANCH" = main
test -z "${CIRCLE_PULL_REQUEST:-}"
test "$(git rev-parse HEAD)" = "$CIRCLE_SHA1"
test "$(uname -m)" = x86_64
test "$(id -un)" = circleci
[[ $PIPELINE_NUMBER =~ ^[1-9][0-9]*$ ]]
: "${DOCKER_USER:?}" "${DOCKER_PASS:?}" "${KUBERNETES_KUBECONFIG_B64:?}"
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 GIT_TERMINAL_PROMPT=0
# Serialize publication on the dedicated runner, including manual retries.
exec 9>"$HOME/.uneat-publish.lock"
flock -w 300 9
hostname
work=$(mktemp -d)
ram=$(mktemp -d /dev/shm/uneat.XXXXXXXX)
cleanup() {
  kill "$monitor" 2>/dev/null || true
  awk 'NR==1 || $1<min {min=$1} END {print "Minimum available KiB:", min}' "$work/memory"
  grep '^oom_kill ' /proc/vmstat
  rm -rf -- "$work" "$ram"
}
grep '^oom_kill ' /proc/vmstat
(while true; do awk '/^MemAvailable:/ {print $2}' /proc/meminfo; sleep 1; done) > "$work/memory" &
monitor=$!
trap cleanup EXIT
export REGISTRY_AUTH_FILE="$ram/auth.json"
printf '%s' "$DOCKER_PASS" | podman login --username "$DOCKER_USER" --password-stdin docker.io
unset DOCKER_USER DOCKER_PASS
printf '%s' "$KUBERNETES_KUBECONFIG_B64" | base64 -d > "$ram/config"
unset KUBERNETES_KUBECONFIG_B64
export KUBECONFIG="$ram/config"
# Only tracked application files from the exact revision enter the build context.
git archive "$CIRCLE_SHA1" flask-app/Dockerfile flask-app/app | (umask 022; tar -x -C "$work")
python3 .circleci/publish-flask.py "$work/flask-app"
