# Case 06 — Expired certificate behind the ingress

**Severity:** SEV-2 · **Duration:** 35 minutes · **Area:** TLS / cert-manager

## Symptoms
- Mobile app users reported "connection not secure"; browsers worked for some users (cached sessions).
- `curl -v https://api.example.com` → `certificate has expired`.

## Investigation
```bash
kubectl get certificate -A
kubectl describe certificate api-tls -n app-production
kubectl get challenges -A
kubectl logs -n cert-manager deploy/cert-manager | grep api-tls
```
- `Certificate` stuck in `Ready=False`; the HTTP-01 `Challenge` was failing with `403`.
- A new WAF rule at the edge blocked `/.well-known/acme-challenge/*` requests for 3 weeks, so renewal silently failed until expiry.

## Resolution
1. Added a WAF exception for the ACME challenge path.
2. Deleted the failed `CertificateRequest` to force re-issuance; certificate issued within 1 minute.

## Prevention
- `CertificateExpiringSoon` alert at 14 days (cert-manager renews at 30 days, so 14 days means renewal has been failing for 2 weeks).
- Switched to **DNS-01** challenges for public endpoints — independent of edge HTTP rules.
- Added external blackbox probe checking certificate expiry from outside the cluster.
