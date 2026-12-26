#!/usr/bin/env bash
set -euo pipefail
umask 077
tmp=$(mktemp -d /dev/shm/vault-tls.XXXXXXXX)
trap 'rm -f "$tmp"/{ca.key,ca.crt,tls.key,tls.csr,tls.crt,ext}; rmdir "$tmp"' EXIT
cd "$tmp"
openssl req -new -x509 -nodes -newkey ec -pkeyopt ec_paramgen_curve:P-256 -days 730 -subj /CN=Vault-local-CA -keyout ca.key -out ca.crt -addext basicConstraints=critical,CA:TRUE -addext keyUsage=critical,keyCertSign
openssl req -new -nodes -newkey ec -pkeyopt ec_paramgen_curve:P-256 -subj /CN=vault.vault.svc -keyout tls.key -out tls.csr
cat >ext <<'SAN'
basicConstraints=critical,CA:FALSE
extendedKeyUsage=serverAuth
subjectAltName=DNS:vault,DNS:vault.vault,DNS:vault.vault.svc,DNS:vault.vault.svc.cluster.local,DNS:vault-0.vault-internal,DNS:vault-0.vault-internal.vault.svc.cluster.local,DNS:localhost,IP:127.0.0.1
SAN
openssl x509 -req -in tls.csr -CA ca.crt -CAkey ca.key -set_serial 1 -days 365 -extfile ext -out tls.crt
openssl verify -CAfile ca.crt -verify_hostname vault.vault.svc.cluster.local tls.crt
kubectl -n vault create secret generic vault-tls --from-file=ca.crt --from-file=tls.key --from-file=tls.crt
kubectl -n vault create configmap vault-ca --from-file=ca.crt
