#!/usr/bin/env bash
set -euo pipefail
umask 077
tmp=$(mktemp -d)
trap 'rm -f "$tmp"/{ca.key,ca.crt,tls.key,tls.csr,tls.crt,ext}; rmdir "$tmp"' EXIT
cd "$tmp"
openssl req -new -x509 -nodes -newkey ec -pkeyopt ec_paramgen_curve:P-256 -days 730 -subj /CN=UNEAT-Vault-LAN -keyout ca.key -out ca.crt -addext basicConstraints=critical,CA:TRUE,pathlen:0 -addext keyUsage=critical,keyCertSign -addext nameConstraints=critical,permitted\;DNS:vault.uneat.home.arpa
openssl req -new -nodes -newkey ec -pkeyopt ec_paramgen_curve:P-256 -subj /CN=vault.uneat.home.arpa -keyout tls.key -out tls.csr
cat >ext <<END
basicConstraints=critical,CA:FALSE
keyUsage=critical,digitalSignature
extendedKeyUsage=serverAuth
subjectAltName=DNS:vault.uneat.home.arpa
END
openssl x509 -req -in tls.csr -CA ca.crt -CAkey ca.key -set_serial 1 -days 365 -extfile ext -out tls.crt
openssl verify -CAfile ca.crt -verify_hostname vault.uneat.home.arpa tls.crt
kubectl -n vault create secret tls vault-lan --cert=tls.crt --key=tls.key
kubectl -n vault create configmap vault-lan-ca --from-file=ca.crt
openssl x509 -in ca.crt -noout -fingerprint -sha256
openssl x509 -in tls.crt -noout -enddate
