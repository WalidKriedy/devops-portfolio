# Case 04 — DNS latency caused by `ndots:5`

**Severity:** SEV-3 · **Area:** Kubernetes networking

## Symptoms
- Calls from pods to an external payment API took ~200ms longer than the same call from the node.
- CoreDNS CPU usage was unusually high; `coredns_dns_requests_total` dominated by `NXDOMAIN`.

## Investigation
```bash
kubectl exec -it api-xxx -- cat /etc/resolv.conf
# search app-production.svc.cluster.local svc.cluster.local cluster.local eu-central-1.compute.internal
# options ndots:5
```
- With `ndots:5`, `api.payments.example.com` (3 dots) is first tried against **every search domain** → 4 failed lookups × (A + AAAA) before the real query.
- `tcpdump -i any port 53` inside the pod confirmed 8–10 DNS queries per outbound connection.

## Resolution
- Set `dnsConfig.options: [{name: ndots, value: "2"}]` on the affected Deployments.
- Used FQDNs with a trailing dot for critical external endpoints.
- Deployed **NodeLocal DNSCache** to cache responses on each node and reduce conntrack races on UDP.

## Result
- p95 outbound latency dropped by ~180ms; CoreDNS QPS reduced by ~70%.
