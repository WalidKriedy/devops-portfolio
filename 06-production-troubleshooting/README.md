# Production Troubleshooting Case Studies

Real-world incident patterns written up in blameless post-mortem format. Environment details are generalized; the investigation steps, root causes and fixes reflect production experience.

| # | Incident | Area | Impact |
|---|---|---|---|
| 01 | [etcd slow disk → API server timeouts](01-etcd-slow-disk.md) | Kubernetes control plane | kubectl / deploys failing intermittently |
| 02 | [Longhorn volume faulted after node reboot](02-longhorn-faulted-volume.md) | Storage | Database pod stuck in `ContainerCreating` |
| 03 | [OOMKilled pods after a dependency upgrade](03-oomkilled-memory-leak.md) | Application / resources | 5xx spikes every ~40 min |
| 04 | [DNS latency from `ndots:5`](04-dns-ndots-latency.md) | Networking | +200ms on every outbound call |
| 05 | [GitLab runner disk full stops all pipelines](05-gitlab-runner-disk-full.md) | CI/CD | All pipelines stuck for 2 hours |
| 06 | [Expired certificate behind ingress](06-certificate-expiry.md) | TLS | Partial outage for mobile clients |

## My standard troubleshooting approach

1. **Stabilize first** — roll back, scale out or fail over before root-causing.
2. **Scope it** — one pod, one node, one AZ, or everything? What changed recently?
3. **Follow the request path** — DNS → LB → ingress → service → pod → dependency.
4. **Use the USE / RED methods** — Utilization, Saturation, Errors for resources; Rate, Errors, Duration for services.
5. **Prove the root cause** — reproduce it or show it in metrics/logs, don't stop at correlation.
6. **Prevent recurrence** — an alert, a guardrail, or automation for every incident.
