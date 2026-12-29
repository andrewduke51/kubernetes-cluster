# BetweenUs dedicated host

The dedicated entry-point playbook calls `roles/nginx/tasks/betweenus-edge.yml`, with the host template and Cloudflare IP list contained in the Nginx role. The same role tasks now run in the daily Nginx reconcile through site.yml. No DNS or zone-wide changes. Do not enable until the dedicated origin certificate is verified, the client and server trust chains are installed, and the private transport is tested. The Cloudflare IP snapshot comes from https://www.cloudflare.com/ips-v4 and https://www.cloudflare.com/ips-v6. Verify the ranges before activation and refresh when they change.

The inactive host returns 503 and can be used to validate a hostname-only Full (strict) configuration rule before activation. Keep the original reverse-proxy.conf first. Check the origin SAN, expiration, key match and CA chain. Protect keys with mode 0600 under /etc/nginx/tls/betweenus. Keep all certificates and keys outside Git.

The public Gateway owns the HTTPRoute and BackendTLSPolicy in the private infrastructure repository. Nginx forwards to both worker-local Gateway replicas over authenticated HTTPS, and the Gateway authenticates independently to the BetweenUs sidecar. The old app NodePort is retained for rollback until cutover verification. The app accepts only the adjacent loopback proxy. Verify client rejection without mTLS, accepted requests with the dedicated client certificate, exact host, verified client IP, no-store, no payload logging, reveal and expiry.

The normal CircleCI Nginx reconcile verifies both Gateway endpoints using the existing client certificate and the dedicated Gateway server CA before installing the new virtual host. The standalone playbook remains useful for a targeted check. Validate nginx -t before reload. Compare the existing sites before and after. To withdraw the app, change the managed configuration to betweenus_active=false. Keep the valid origin certificate in place for strict TLS. Restore the previous dedicated config from its backup if required. Never disable zone-wide TLS validation.

## Live deployment (December 26, 2026)

Cloudflare configuration rule **BetweenUs strict origin TLS** matches only `http.host eq "betweenus.uneat.space"` and sets SSL to Strict. Zone-wide SSL and DNS are unchanged. The selected Origin CA wildcard certificate covers `*.uneat.space` and `uneat.space`, expires 2041-12-23 02:34 UTC, and its private key is kept on Nginx. The internal mTLS client certificate expires 2028-12-26 02:45 UTC; renew both client and server leaf certificates before then.

The dedicated vhost was initially activated on the original app NodePort. The shared Gateway migration switches the vhost to both workers on the single public Gateway NodePort 32446; the existing default virtual host and DNS are unchanged. Public HTTPS and the synthetic browser create, decrypt and replay tests passed; a 60-second synthetic secret also expired and returned HTTP 410 as expected.
