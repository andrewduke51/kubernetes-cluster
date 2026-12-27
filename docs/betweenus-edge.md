# BetweenUs dedicated host

This playbook is separate from the daily reconcile. No DNS or zone-wide changes. Do not enable until the dedicated origin certificate is verified, the client and server trust chains are installed, and the private transport is tested. The Cloudflare IP snapshot comes from https://www.cloudflare.com/ips-v4 and https://www.cloudflare.com/ips-v6. Verify the ranges before activation and refresh when they change.

The inactive host returns 503 and can be used to validate a hostname-only Full (strict) configuration rule before activation. Keep the original reverse-proxy.conf first. Check the origin SAN, expiration, key match and CA chain. Protect keys with mode 0600 under /etc/nginx/tls/betweenus. Keep all certificates and keys outside Git.

Use the BetweenUs chart transport option and staging/transport.yaml.in with only the proxy address. Confirm the worker hosting the ready pod and its private DNS name. Local traffic policy preserves the proxy source IP. Reselect the worker if the pod moves. The app accepts only the adjacent loopback proxy. Verify client rejection without mTLS, accepted requests with the dedicated client certificate, exact host, verified client IP, no-store, no payload logging, reveal and expiry.

Run ansible/playbooks/betweenus-edge.yml with the tracked inventory, betweenus_worker set to the verified worker FQDN and betweenus_active=true only after the checks. Validate nginx -t before reload. Compare the existing sites before and after. To withdraw the app set betweenus_active=false. Keep the valid origin certificate in place for strict TLS. Restore the previous dedicated config from its backup if required. Never disable zone-wide TLS validation.
