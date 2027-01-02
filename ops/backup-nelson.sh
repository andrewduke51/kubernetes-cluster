#!/usr/bin/env bash
set -euo pipefail
set +x

: "${KUBERNETES_KUBECONFIG_B64:?Set the deployment kubeconfig in CircleCI}"
: "${CIRCLE_OIDC_TOKEN_V3:?CircleCI OIDC v3 token is required}"
: "${AWS_ROLE_ARN:?Set the AWS role ARN in the deployment context}"
: "${MONGODB_BACKUP_BUCKET:?Set the backup bucket in CircleCI}"
test "$CIRCLE_BRANCH" = main

umask 077
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
export KUBECONFIG="$work/kubeconfig"
printf '%s' "$KUBERNETES_KUBECONFIG_B64" | base64 -d > "$KUBECONFIG"
unset KUBERNETES_KUBECONFIG_B64

unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN AWS_PROFILE AWS_DEFAULT_PROFILE
export AWS_EC2_METADATA_DISABLED=true AWS_SHARED_CREDENTIALS_FILE=/dev/null AWS_CONFIG_FILE=/dev/null
export AWS_REGION=us-east-1 AWS_DEFAULT_REGION=us-east-1
export AWS_WEB_IDENTITY_TOKEN_FILE="$work/oidc"
export AWS_ROLE_SESSION_NAME="nelson-backup-${CIRCLE_BUILD_NUM}"
printf '%s' "$CIRCLE_OIDC_TOKEN_V3" > "$AWS_WEB_IDENTITY_TOKEN_FILE"
unset CIRCLE_OIDC_TOKEN CIRCLE_OIDC_TOKEN_V2 CIRCLE_OIDC_TOKEN_V3

filename="mongodb-$(date -u +%m-%d-%Y).archive.gz"
archive="$work/$filename"
key="mongodb/nelson/$filename"

echo 'Creating compressed Nelson MongoDB archive...'
if ! kubectl -n mongo exec mongo-statefulset-0 -c mongo -- mongodump \
    --db ips --archive --gzip --quiet > "$archive" 2> "$work/dump.log"; then
  echo 'MongoDB dump failed; no backup uploaded.' >&2
  exit 1
fi
test -s "$archive"
gzip -t "$archive"
bytes=$(wc -c < "$archive")

echo 'Uploading archive to private backup storage...'
if ! aws s3 cp "$archive" "s3://$MONGODB_BACKUP_BUCKET/$key" \
    --only-show-errors > "$work/upload.log" 2>&1; then
  echo 'S3 upload failed.' >&2
  exit 1
fi

if ! uploaded=$(aws s3api head-object --bucket "$MONGODB_BACKUP_BUCKET" \
    --key "$key" --query ContentLength --output text 2> "$work/verify.log"); then
  echo 'S3 object verification failed.' >&2
  exit 1
fi
test "$uploaded" -eq "$bytes"
echo "Nelson backup verified: $filename ($bytes bytes)."
